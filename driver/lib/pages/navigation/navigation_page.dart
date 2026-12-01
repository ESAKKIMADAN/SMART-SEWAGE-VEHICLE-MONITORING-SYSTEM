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
  Uint8List? _capturedBytes;
  String? _capturedName;
  DateTime? _capturedAt;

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

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Visual Route Map
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 185,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: vehicleLatLng,
                initialZoom: 13.0,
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
                    Marker(
                      point: vehicleLatLng,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.local_shipping,
                        color: Colors.blue,
                        size: 32,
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
          ),
        ),
        const SizedBox(height: 10),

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
          trailing: geofence == null
              ? null
              : StatusChip(
                  label: geofence.isInside ? s.insidePlace : s.outsidePlace,
                  color: geofence.isInside ? Colors.green : Colors.orange,
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeyValueRow(
                label: s.customerPlace,
                value: trip.collectionLocation,
              ),
              KeyValueRow(
                label: s.releasePlace,
                value: trip.disposalLocationName,
              ),
              if (geofence != null)
                KeyValueRow(
                  label: s.distance,
                  value: GeoUtils.formatDistance(geofence.distanceMeters),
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

              // Step A: At Customer Place -> Work Done
              if (trip.status == TripStatus.started)
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: store.isBusy
                        ? null
                        : () => store.markCustomerWorkDone(trip),
                    icon: const Icon(Icons.check),
                    label: Text(
                      s.workDoneButton,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),

              // Step B: Going to Release Place -> Reached Release Place
              if (isHeadingToDisposal) ...[
                if (disposal != null && kIsWeb)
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
                    onPressed: store.isBusy
                        ? null
                        : () => store.transitionTrip(
                              trip,
                              TripStatus.disposalPending,
                            ),
                    icon: const Icon(Icons.place),
                    label: Text(
                      s.reachedPlaceButton,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
              ],

              // Step C: At Release Place -> Take Live Picture + ML Recognition -> Finish
              if (isAtDisposalPhotoStep) ...[
                if (!trip.hasDisposalPhoto) ...[
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: store.isBusy ? null : _captureLivePicture,
                      icon: const Icon(Icons.camera_alt),
                      label: Text(
                        s.takePictureButton,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  if (kIsWeb && !store.repository.isRemote)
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
                        onPressed:
                            store.isBusy ? null : () => _verifyAndUpload(trip),
                        icon: const Icon(Icons.verified),
                        label: Text(s.verifyAndUpload),
                      ),
                    ),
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
                      onPressed: store.isBusy ||
                              (geofence != null && !geofence.isInside)
                          ? null
                          : () async {
                              final ok = await store.transitionTrip(
                                trip,
                                TripStatus.completed,
                              );
                              if (ok) widget.onTripFinished();
                            },
                      icon: const Icon(Icons.task_alt),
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
          if (trip.mlLabels.isNotEmpty) ...[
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
