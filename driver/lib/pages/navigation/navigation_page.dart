import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/geo_utils.dart';
import '../../models/alert_model.dart';
import '../../models/trip_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 2: Interactive Route Map + Guided Workflow:
/// Start -> Customer Place ("Work Done") -> Release Place ("Reached Place")
/// -> Live Picture + ML Recognition -> "Finish".
class NavigationPage extends StatefulWidget {
  const NavigationPage({
    super.key,
    required this.store,
    required this.onTripFinished,
  });

  final DriverStore store;
  final VoidCallback onTripFinished;

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  final ImagePicker _picker = ImagePicker();
  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _isMapExpanded = false;
  LatLng? _lastCenteredPoint;
  Uint8List? _capturedBytes;
  String? _capturedName;
  DateTime? _capturedAt;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _captureLivePicture() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturedBytes = bytes;
        _capturedName = file.name;
        _capturedAt = DateTime.now();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  void _attachWebTestShot() {
    final now = DateTime.now();
    setState(() {
      _capturedBytes = Uint8List.fromList(
        utf8.encode('SEWAGE-VEHICLE-${now.millisecondsSinceEpoch}'),
      );
      _capturedName = 'live_shot_${now.millisecondsSinceEpoch}.jpg';
      _capturedAt = now;
    });
  }

  Future<void> _verifyAndUpload(TripModel trip) async {
    if (_capturedBytes == null || _capturedName == null) return;
    final ok = await widget.store.uploadDisposalPhoto(
      trip: trip,
      imageBytes: _capturedBytes!,
      fileName: _capturedName!,
      allowOutsideGeofence: false,
    );
    if (ok && mounted) {
      setState(() {
        _capturedBytes = null;
        _capturedName = null;
        _capturedAt = null;
      });
    }
  }

  Future<void> _showProblemDialog(BuildContext context) async {
    final s = widget.store.strings;
    var selectedType = AlertType.unexpectedStoppage;
    var selectedSeverity = AlertSeverity.warning;
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(s.reportProblemTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<AlertType>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: s.problemType,
                    border: const OutlineInputBorder(),
                  ),
                  items: AlertType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(s.alertTypeLabel(t)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AlertSeverity>(
                  initialValue: selectedSeverity,
                  decoration: InputDecoration(
                    labelText: s.urgency,
                    border: const OutlineInputBorder(),
                  ),
                  items: AlertSeverity.values
                      .map(
                        (sev) => DropdownMenuItem(
                          value: sev,
                          child: Text(s.severityLabel(sev)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedSeverity = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: controller,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: s.writeDetails,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.dismiss),
            ),
            FilledButton(
              onPressed: () async {
                final ok = await widget.store.reportStoppageOrProblem(
                  type: selectedType,
                  severity: selectedSeverity,
                  message: controller.text,
                );
                if (ok && ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(s.sendReport),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;
    final trip = store.activeTrip;
    final gps = store.currentGps;
    final disposal = store.activeDisposalLocation;
    final geofence = store.activeDisposalGeofence;

    if (trip == null || !trip.status.isOngoing) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: SectionCard(
          title: s.routeMap,
          child: Text(s.noActiveTripOnMap),
        ),
      );
    }

    final vehicleLatLng = LatLng(
      gps?.latitude ?? trip.collectionLat ?? 12.6921,
      gps?.longitude ?? trip.collectionLng ?? 79.9760,
    );
    final customerLatLng = trip.collectionLat != null && trip.collectionLng != null
        ? LatLng(trip.collectionLat!, trip.collectionLng!)
        : null;
    final disposalLatLng = disposal != null
        ? LatLng(disposal.latitude, disposal.longitude)
        : null;

    final isHeadingToCustomer =
        trip.status == TripStatus.assigned || trip.status == TripStatus.started;
    final isHeadingToDisposal = trip.status == TripStatus.collectionCompleted ||
        trip.status == TripStatus.inTransit;
    final isAtDisposalPhotoStep = trip.status == TripStatus.disposalPending;

    final targetLatLng = isHeadingToCustomer
        ? (customerLatLng ?? disposalLatLng)
        : disposalLatLng;
    final clientDistance = store.distanceToCollectionMeters;
    final atClient = store.isAtClientLocation;
    final atDisposal = store.isAtDisposalLocation;
    final startLatLng = trip.startLat != null && trip.startLng != null
        ? LatLng(trip.startLat!, trip.startLng!)
        : null;

    if (_mapReady &&
        (_lastCenteredPoint == null ||
            _lastCenteredPoint!.latitude != vehicleLatLng.latitude ||
            _lastCenteredPoint!.longitude != vehicleLatLng.longitude)) {
      _lastCenteredPoint = vehicleLatLng;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mapReady) {
          _mapController.move(vehicleLatLng, 14.0);
        }
      });
    }

    final screenHeight = MediaQuery.sizeOf(context).height;
    final mapHeight = _isMapExpanded
        ? (screenHeight * 0.72).clamp(420.0, 680.0)
        : (screenHeight * 0.45).clamp(340.0, 480.0);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Visual Route Map with auto-centering, expand toggle, and Update My GPS button
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: mapHeight,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: vehicleLatLng,
                    initialZoom: 14.0,
                    onMapReady: () {
                      _mapReady = true;
                      _lastCenteredPoint = vehicleLatLng;
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.chengalpattu.sewage_driver_app',
                    ),
                    if (disposalLatLng != null && disposal != null)
                      CircleLayer(
                        circles: [
                          if (customerLatLng != null)
                            CircleMarker(
                              point: customerLatLng,
                              radius: trip.collectionGeofenceMeters,
                              useRadiusInMeter: true,
                              color: Colors.orange.withValues(alpha: 0.16),
                              borderColor: Colors.orange.shade700,
                              borderStrokeWidth: 2,
                            ),
                          CircleMarker(
                            point: disposalLatLng,
                            radius: disposal.geofenceRadiusMeters,
                            useRadiusInMeter: true,
                            color: Colors.green.withValues(alpha: 0.20),
                            borderColor: Colors.green.shade700,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [
                            ?startLatLng,
                            vehicleLatLng,
                            ?customerLatLng,
                            ?disposalLatLng,
                          ],
                          color: Colors.teal.shade700,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        if (startLatLng != null)
                          Marker(
                            point: startLatLng,
                            width: 32,
                            height: 32,
                            child: const Icon(
                              Icons.play_circle_fill,
                              color: Colors.teal,
                              size: 26,
                            ),
                          ),
                        Marker(
                          point: vehicleLatLng,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.local_shipping,
                            color: Colors.blue,
                            size: 34,
                          ),
                        ),
                        if (customerLatLng != null)
                          Marker(
                            point: customerLatLng,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.orange,
                              size: 34,
                            ),
                          ),
                        if (disposalLatLng != null)
                          Marker(
                            point: disposalLatLng,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.flag,
                              color: Colors.green,
                              size: 32,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: IconButton.filledTonal(
                    tooltip: _isMapExpanded ? 'Normal Map' : 'Expand Map',
                    onPressed: () =>
                        setState(() => _isMapExpanded = !_isMapExpanded),
                    icon: Icon(
                      _isMapExpanded
                          ? Icons.fullscreen_exit
                          : Icons.fullscreen,
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: store.isBusy
                        ? null
                        : () async {
                            final pt = await store.captureSingleGpsFix();
                            if (pt != null && mounted && _mapReady) {
                              _mapController.move(
                                LatLng(pt.latitude, pt.longitude),
                                14.5,
                              );
                            }
                          },
                    icon: const Icon(Icons.my_location, size: 18),
                    label: Text(s.updateLocation),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '🔵 ${s.currentLocation}  •  🟠 ${s.customerPlace}  •  🟢 ${s.releasePlace}',
          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),

        // Quick Map Actions: Google Maps + GPS Update + Report Problem
        Row(
          children: [
            if (targetLatLng != null)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openGoogleMaps(
                    targetLatLng.latitude,
                    targetLatLng.longitude,
                  ),
                  icon: const Icon(Icons.directions),
                  label: Text(s.openGoogleMaps),
                ),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showProblemDialog(context),
                icon: const Icon(Icons.report_problem, color: Colors.orange),
                label: Text(s.reportProblemButton),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Guided Trip Step Card
        SectionCard(
          title: '${trip.tripCode} • ${s.tripStatusLabel(trip.status)}',
          trailing: isHeadingToCustomer
              ? StatusChip(
                  label: atClient ? s.atClientPlace : s.notAtClientPlace,
                  color: atClient ? Colors.green : Colors.orange,
                )
              : (geofence == null
                  ? null
                  : StatusChip(
                      label:
                          atDisposal ? s.insidePlace : s.outsidePlace,
                      color: atDisposal ? Colors.green : Colors.orange,
                    )),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeyValueRow(
                label: s.currentLocation,
                value: gps == null
                    ? '-'
                    : '${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)} (${gps.isSimulated ? s.demoGpsLabel : s.liveGpsLabel})',
                valueColor: gps?.isSimulated == false ? Colors.green.shade800 : null,
              ),
              if (trip.startLat != null && trip.startLng != null)
                KeyValueRow(
                  label: s.startedFrom,
                  value:
                      '${trip.startLat!.toStringAsFixed(5)}, ${trip.startLng!.toStringAsFixed(5)} (${formatDateTime(trip.startedAt)})',
                ),
              KeyValueRow(
                label: s.customerPlace,
                value: trip.collectionLocation,
              ),
              KeyValueRow(
                label: s.releasePlace,
                value: trip.disposalLocationName,
              ),
              if (isHeadingToCustomer && clientDistance != null)
                KeyValueRow(
                  label: s.distance,
                  value:
                      '${GeoUtils.formatDistance(clientDistance)} (<= ${trip.collectionGeofenceMeters.round()} m)',
                  valueColor: atClient ? Colors.green : Colors.orange.shade800,
                )
              else if (geofence != null)
                KeyValueRow(
                  label: s.distance,
                  value:
                      '${GeoUtils.formatDistance(geofence.distanceMeters)} (<= ${geofence.location.geofenceRadiusMeters.round()} m)',
                  valueColor: atDisposal ? Colors.green : Colors.orange.shade800,
                ),
              const SizedBox(height: 12),

              if (trip.status == TripStatus.assigned)
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed:
                        store.isBusy ? null : () => store.startWorkTrip(trip),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(s.startButton),
                  ),
                ),

              // Step A: At Client House -> Dropped / Work Done (locked until reached)
              if (trip.status == TripStatus.started) ...[
                if (!atClient)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      s.reachClientFirst,
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (!atClient &&
                    customerLatLng != null &&
                    kIsWeb &&
                    !store.repository.isRemote)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: () => store.emitSimulatedPoint(
                        latitude: customerLatLng.latitude,
                        longitude: customerLatLng.longitude,
                        speedMps: 1.0,
                      ),
                      child: Text(
                        s.t(
                          'Demo: Arrive at Client House',
                          'டெமோ: வாடிக்கையாளர் வீட்டை அடைந்ததாகக் காட்டு',
                        ),
                      ),
                    ),
                  ),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: (store.isBusy || !atClient)
                        ? null
                        : () => store.markCustomerWorkDone(trip),
                    icon: Icon(atClient ? Icons.check : Icons.lock),
                    label: Text(
                      s.workDoneButton,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],

              // Step B: Going to Allocated Release Place -> Reached Place (locked until reached)
              if (isHeadingToDisposal) ...[
                if (!atDisposal)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      s.reachDisposalFirst,
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (!atDisposal &&
                    disposal != null &&
                    kIsWeb &&
                    !store.repository.isRemote)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: () => store.emitSimulatedPoint(
                        latitude: disposal.latitude,
                        longitude: disposal.longitude,
                        speedMps: 2.0,
                      ),
                      child: Text(
                        s.t(
                          'Demo: Arrive at Release Place',
                          'டெமோ: இறக்கும் இடத்தை அடைந்ததாகக் காட்டு',
                        ),
                      ),
                    ),
                  ),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: (store.isBusy || !atDisposal)
                        ? null
                        : () => store.markReachedDisposalPlace(trip),
                    icon: Icon(atDisposal ? Icons.place : Icons.lock),
                    label: Text(
                      s.reachedPlaceButton,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
              ],

              // Step C: At Allocated Release Place -> Live Photo + ML Check + Finish
              if (isAtDisposalPhotoStep) ...[
                if (!atDisposal)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      s.reachDisposalFirst,
                      style: TextStyle(
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (!trip.hasDisposalPhoto) ...[
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: (store.isBusy || !atDisposal)
                          ? null
                          : _captureLivePicture,
                      icon: Icon(atDisposal ? Icons.camera_alt : Icons.lock),
                      label: Text(
                        s.takePictureButton,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  if (atDisposal && kIsWeb && !store.repository.isRemote)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _attachWebTestShot,
                        child: const Text('Web Live Shot (Demo)'),
                      ),
                    ),
                  if (_capturedBytes != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _capturedBytes!,
                        height: 140,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          padding: const EdgeInsets.all(10),
                          color: Colors.grey.shade100,
                          child: Text(
                            '$_capturedName (${formatDateTime(_capturedAt)})',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: (store.isBusy || !atDisposal)
                            ? null
                            : () => _verifyAndUpload(trip),
                        icon: const Icon(Icons.verified),
                        label: Text(s.verifyAndUpload),
                      ),
                    ),
                  ],
                  if (store.lastMlVerification != null) ...[
                    const SizedBox(height: 10),
                    _MlVerificationBox(store: store, trip: trip),
                  ],
                ] else ...[
                  _MlVerificationBox(store: store, trip: trip),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                      ),
                      onPressed: (store.isBusy ||
                              !atDisposal ||
                              !trip.mlVerified)
                          ? null
                          : () async {
                              final ok = await store.finishTrip(trip);
                              if (ok) widget.onTripFinished();
                            },
                      icon: Icon(
                        (atDisposal && trip.mlVerified)
                            ? Icons.task_alt
                            : Icons.lock,
                      ),
                      label: Text(
                        s.finishButton,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MlVerificationBox extends StatelessWidget {
  const _MlVerificationBox({required this.store, required this.trip});

  final DriverStore store;
  final TripModel trip;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final ml = store.lastMlVerification;
    final vehicleOk = ml?.vehicleRecognized ?? trip.mlVerified;
    final locationOk =
        ml?.atDisposalLocation ?? (store.activeDisposalGeofence?.isInside ?? true);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (vehicleOk && locationOk)
            ? Colors.green.shade50
            : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (vehicleOk && locationOk) ? Colors.green : Colors.orange,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.mlCheckTitle,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                vehicleOk ? Icons.check_circle : Icons.cancel,
                color: vehicleOk ? Colors.green : Colors.red,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(vehicleOk ? s.mlVehicleOk : s.mlVehicleFail),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                locationOk ? Icons.check_circle : Icons.cancel,
                color: locationOk ? Colors.green : Colors.red,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(locationOk ? s.mlLocationOk : s.mlLocationFail),
              ),
            ],
          ),
          if (ml != null && ml.detectedLabels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'ML: ${ml.detectedLabels.join(', ')}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
            ),
          ] else if (trip.mlLabels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'ML: ${trip.mlLabels}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
            ),
          ],
        ],
      ),
    );
  }
}
