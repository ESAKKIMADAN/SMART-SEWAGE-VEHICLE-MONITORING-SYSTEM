import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../core/config/demo_presentation.dart';
import '../../core/utils/geo_utils.dart';
import '../../models/alert_model.dart';
import '../../models/trip_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';
import '../scanner/live_vehicle_scanner_page.dart';

/// Page 2: Reference-inspired clean tracking screen:
/// Top interactive route map + floating controls, and light-green bottom
/// details & action panel with dotted 4-step progress and coordinate locks.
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
  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _isMapExpanded = false;
  LatLng? _lastCenteredPoint;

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

  Future<void> _openLiveVehicleScanner(TripModel trip, bool atDisposal) async {
    final store = widget.store;
    final disposalName =
        store.activeDisposalLocation?.name ?? trip.disposalLocationName;
    final expectedPlate =
        store.vehicle?.registrationNumber ?? trip.vehicleNumber;

    final scanOutput = await Navigator.of(context).push<LiveScanOutput>(
      MaterialPageRoute(
        builder: (_) => LiveVehicleScannerPage(
          mode: ScannerMode.disposalVerify,
          strings: store.strings,
          expectedVehicleNumber: expectedPlate,
          disposalSiteName: disposalName,
          isInsideDisposalGeofence: atDisposal,
          allowDemoFallback:
              DemoPresentation.enabled || !store.repository.isRemote,
        ),
      ),
    );
    if (!mounted || scanOutput == null || scanOutput.mlResult == null) return;

    await store.completeLiveScannerVerification(
      trip: trip,
      mlResult: scanOutput.mlResult!,
      samplePhotoBytes: scanOutput.samplePhotoBytes,
      samplePhotoFileName: scanOutput.samplePhotoFileName,
    );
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

  int _stepperIndex(TripStatus status) {
    return switch (status) {
      TripStatus.assigned => 0,
      TripStatus.started => 0,
      TripStatus.collectionCompleted => 1,
      TripStatus.inTransit => 1,
      TripStatus.disposalPending => 2,
      TripStatus.completed => 3,
      TripStatus.cancelled => 0,
    };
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
        padding: const EdgeInsets.all(16),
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
    final customerLatLng =
        trip.collectionLat != null && trip.collectionLng != null
            ? LatLng(trip.collectionLat!, trip.collectionLng!)
            : null;
    final disposalLatLng =
        disposal != null ? LatLng(disposal.latitude, disposal.longitude) : null;
    final startLatLng = trip.startLat != null && trip.startLng != null
        ? LatLng(trip.startLat!, trip.startLng!)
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSheetHeight = _isMapExpanded
            ? (constraints.maxHeight * 0.28).clamp(155.0, 210.0)
            : (constraints.maxHeight * 0.56).clamp(290.0, 440.0);

        return Stack(
          children: [
            // Full-bleed Map filling behind the rounded bottom sheet
            Positioned.fill(
              child: FlutterMap(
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
                    userAgentPackageName: 'com.chengalpattu.sewage_vehicle_app',
                  ),
                  if (disposalLatLng != null && disposal != null)
                    CircleLayer(
                      circles: [
                        if (customerLatLng != null)
                          CircleMarker(
                            point: customerLatLng,
                            radius: trip.collectionGeofenceMeters,
                            useRadiusInMeter: true,
                            color: DriverApp.logoGreen.withValues(alpha: 0.14),
                            borderColor: DriverApp.logoGreen,
                            borderStrokeWidth: 2,
                          ),
                        CircleMarker(
                          point: disposalLatLng,
                          radius: disposal.geofenceRadiusMeters,
                          useRadiusInMeter: true,
                          color: Colors.teal.withValues(alpha: 0.16),
                          borderColor: Colors.teal.shade700,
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
                        color: DriverApp.blackText,
                        strokeWidth: 4,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      if (startLatLng != null)
                        Marker(
                          point: startLatLng,
                          width: 28,
                          height: 28,
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_circle_fill,
                              color: Colors.teal,
                              size: 22,
                            ),
                          ),
                        ),
                      Marker(
                        point: vehicleLatLng,
                        width: 44,
                        height: 44,
                        child: Container(
                          decoration: BoxDecoration(
                            color: DriverApp.blackText,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.navigation,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      if (customerLatLng != null)
                        Marker(
                          point: customerLatLng,
                          width: 38,
                          height: 38,
                          child: Container(
                            decoration: BoxDecoration(
                              color: DriverApp.logoGreen
                                  .withValues(alpha: 0.25),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: DriverApp.logoGreen,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (disposalLatLng != null)
                        Marker(
                          point: disposalLatLng,
                          width: 38,
                          height: 38,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.teal.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Colors.teal.shade700,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.flag,
                                  color: Colors.white,
                                  size: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Top-left Expand / Collapse Map Floating Circle
            Positioned(
              top: 12,
              left: 12,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 2,
                child: IconButton(
                  tooltip: _isMapExpanded ? 'Normal Map' : 'Expand Map',
                  onPressed: () =>
                      setState(() => _isMapExpanded = !_isMapExpanded),
                  icon: Icon(
                    _isMapExpanded ? Icons.fullscreen_exit : Icons.fullscreen,
                    color: DriverApp.blackText,
                  ),
                ),
              ),
            ),

            // Top-right Update My GPS Floating Pill
            Positioned(
              top: 12,
              right: 12,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                elevation: 2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: store.isBusy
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
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.my_location,
                          size: 17,
                          color: DriverApp.logoGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          s.updateLocation,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: DriverApp.blackText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Fixed Bottom Light Green Card (anchored cleanly above NavigationBar)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                constraints: BoxConstraints(maxHeight: maxSheetHeight),
                decoration: const BoxDecoration(
                  color: DriverApp.lightGreenCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(color: DriverApp.lightGreenBorder, width: 1.5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 14,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tappable Handle to toggle compact / full sheet
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          setState(() => _isMapExpanded = !_isMapExpanded),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: DriverApp.subtleLabel
                                  .withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Header Row: Trip ID + Status Pill
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.t('Trip ID', 'பயண எண்'),
                                style: const TextStyle(
                                  color: DriverApp.subtleLabel,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                trip.tripCode,
                                style: const TextStyle(
                                  color: DriverApp.blackText,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: DriverApp.lightGreenBorder),
                          ),
                          child: Text(
                            s.tripStatusLabel(trip.status),
                            style: const TextStyle(
                              color: DriverApp.blackText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (!_isMapExpanded) ...[
                      const SizedBox(height: 12),
                      DottedTripStepper(currentStep: _stepperIndex(trip.status)),
                      const SizedBox(height: 12),

                      // Scrollable middle details inside the fixed card
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _SheetMetric(
                                      label: s.customerPlace,
                                      value: trip.collectionLocation,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _SheetMetric(
                                      label: s.releasePlace,
                                      value: trip.disposalLocationName,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _SheetMetric(
                                      label: s.startedFrom,
                                      value: trip.startLat != null &&
                                              trip.startLng != null
                                          ? '${trip.startLat!.toStringAsFixed(4)}, ${trip.startLng!.toStringAsFixed(4)}'
                                          : formatDateTime(trip.scheduledAt),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _SheetMetric(
                                      label: s.currentLocation,
                                      value: gps == null
                                          ? '-'
                                          : '${gps.latitude.toStringAsFixed(4)}, ${gps.longitude.toStringAsFixed(4)}',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _SheetMetric(
                                      label: s.distance,
                                      value: isHeadingToCustomer &&
                                              clientDistance != null
                                          ? '${GeoUtils.formatDistance(clientDistance)} (<= ${trip.collectionGeofenceMeters.round()} m)'
                                          : geofence != null
                                              ? '${GeoUtils.formatDistance(geofence.distanceMeters)} (<= ${geofence.location.geofenceRadiusMeters.round()} m)'
                                              : '-',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _SheetMetric(
                                      label: s.t(
                                        'Location Check',
                                        'இடம் சரிபார்ப்பு',
                                      ),
                                      value: isHeadingToCustomer
                                          ? (atClient
                                              ? s.atClientPlace
                                              : s.notAtClientPlace)
                                          : (atDisposal
                                              ? s.insidePlace
                                              : s.outsidePlace),
                                      valueColor: (isHeadingToCustomer
                                              ? atClient
                                              : atDisposal)
                                          ? DriverApp.logoGreen
                                          : Colors.orange.shade900,
                                    ),
                                  ),
                                ],
                              ),
                              if (trip.status == TripStatus.started &&
                                  !atClient) ...[
                                const SizedBox(height: 10),
                                Text(
                                  s.reachClientFirst,
                                  style: TextStyle(
                                    color: Colors.orange.shade900,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (customerLatLng != null &&
                                    (DemoPresentation.enabled ||
                                        !store.repository.isRemote))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          store.emitSimulatedPoint(
                                        latitude: customerLatLng.latitude,
                                        longitude: customerLatLng.longitude,
                                        speedMps: 1.0,
                                      ),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 16,
                                        color: DriverApp.logoGreen,
                                      ),
                                      label: Text(
                                        s.t(
                                          'Demo: Go to Client House',
                                          'டெமோ: வாடிக்கையாளர் வீட்டிற்கு செல்',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: DriverApp.logoGreen,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                              if (isHeadingToDisposal && !atDisposal) ...[
                                const SizedBox(height: 10),
                                Text(
                                  s.reachDisposalFirst,
                                  style: TextStyle(
                                    color: Colors.orange.shade900,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (disposal != null &&
                                    (DemoPresentation.enabled ||
                                        !store.repository.isRemote))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          store.emitSimulatedPoint(
                                        latitude: disposal.latitude,
                                        longitude: disposal.longitude,
                                        speedMps: 2.0,
                                      ),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 16,
                                        color: DriverApp.logoGreen,
                                      ),
                                      label: Text(
                                        s.t(
                                          'Demo: Go to Final Place',
                                          'டெமோ: இறுதி இடத்திற்கு செல்',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: DriverApp.logoGreen,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                              if (isAtDisposalPhotoStep) ...[
                                const SizedBox(height: 10),
                                if (!atDisposal)
                                  Text(
                                    s.reachDisposalFirst,
                                    style: TextStyle(
                                      color: Colors.orange.shade900,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                else if (!trip.mlVerified)
                                  Text(
                                    s.scannerSubtitle,
                                    style: const TextStyle(
                                      color: DriverApp.logoGreen,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                if (store.lastMlVerification != null ||
                                    trip.mlVerified) ...[
                                  const SizedBox(height: 8),
                                  _MlVerificationBox(store: store, trip: trip),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 10),

                    // Pinned Bottom Action Strip (Clean White Pill Bar)
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: DriverApp.lightGreenBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildPrimaryActionButton(
                              trip: trip,
                              atClient: atClient,
                              atDisposal: atDisposal,
                              isHeadingToDisposal: isHeadingToDisposal,
                              isAtDisposalPhotoStep: isAtDisposalPhotoStep,
                            ),
                          ),
                          if (targetLatLng != null) ...[
                            const SizedBox(width: 8),
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: DriverApp.logoGreen,
                              child: IconButton(
                                tooltip: s.openGoogleMaps,
                                onPressed: () => _openGoogleMaps(
                                  targetLatLng.latitude,
                                  targetLatLng.longitude,
                                ),
                                icon: const Icon(
                                  Icons.directions,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: DriverApp.lightGreenCard,
                            child: IconButton(
                              tooltip: s.reportProblemButton,
                              onPressed: () => _showProblemDialog(context),
                              icon: const Icon(
                                Icons.report_problem_outlined,
                                color: DriverApp.blackText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPrimaryActionButton({
    required TripModel trip,
    required bool atClient,
    required bool atDisposal,
    required bool isHeadingToDisposal,
    required bool isAtDisposalPhotoStep,
  }) {
    final store = widget.store;
    final s = store.strings;

    if (trip.status == TripStatus.assigned) {
      return SizedBox(
        height: 46,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: DriverApp.logoGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: store.isBusy ? null : () => store.startWorkTrip(trip),
          icon: const Icon(Icons.play_arrow),
          label: Text(s.startButton),
        ),
      );
    }

    if (trip.status == TripStatus.started) {
      return SizedBox(
        height: 46,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor:
                atClient ? DriverApp.logoGreen : DriverApp.lightGreenCard,
            disabledBackgroundColor: DriverApp.lightGreenCard,
            disabledForegroundColor: DriverApp.subtleLabel,
          ),
          onPressed: (store.isBusy || !atClient)
              ? null
              : () => store.markCustomerWorkDone(trip),
          icon: Icon(atClient ? Icons.check : Icons.lock),
          label: Text(s.workDoneButton),
        ),
      );
    }

    if (isHeadingToDisposal) {
      return SizedBox(
        height: 46,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor:
                atDisposal ? DriverApp.logoGreen : DriverApp.lightGreenCard,
            disabledBackgroundColor: DriverApp.lightGreenCard,
            disabledForegroundColor: DriverApp.subtleLabel,
          ),
          onPressed: (store.isBusy || !atDisposal)
              ? null
              : () => store.markReachedDisposalPlace(trip),
          icon: Icon(atDisposal ? Icons.place : Icons.lock),
          label: Text(s.reachedPlaceButton),
        ),
      );
    }

    if (isAtDisposalPhotoStep && !trip.mlVerified) {
      return SizedBox(
        height: 46,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor:
                atDisposal ? DriverApp.logoGreen : DriverApp.lightGreenCard,
            disabledBackgroundColor: DriverApp.lightGreenCard,
            disabledForegroundColor: DriverApp.subtleLabel,
          ),
          onPressed: (store.isBusy || !atDisposal)
              ? null
              : () => _openLiveVehicleScanner(trip, atDisposal),
          icon: Icon(atDisposal ? Icons.qr_code_scanner : Icons.lock),
          label: Text(s.takePictureButton),
        ),
      );
    }

    final canFinish = atDisposal && trip.mlVerified;
    return SizedBox(
      height: 46,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor:
              canFinish ? DriverApp.blackText : DriverApp.lightGreenCard,
          disabledBackgroundColor: DriverApp.lightGreenCard,
          disabledForegroundColor: DriverApp.subtleLabel,
        ),
        onPressed: (store.isBusy || !canFinish)
            ? null
            : () async {
                final ok = await store.finishTrip(trip);
                if (ok) widget.onTripFinished();
              },
        icon: Icon(canFinish ? Icons.task_alt : Icons.lock),
        label: Text(s.finishButton),
      ),
    );
  }
}

class _SheetMetric extends StatelessWidget {
  const _SheetMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: DriverApp.subtleLabel,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor ?? DriverApp.blackText,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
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
    final plateOk = ml?.plateMatched ?? trip.mlVerified;
    final liveOk = ml?.livenessPassed ?? trip.mlVerified;
    final locationOk =
        ml?.atDisposalLocation ?? (store.activeDisposalGeofence?.isInside ?? true);
    final allOk = vehicleOk && plateOk && liveOk && locationOk;

    Widget checkLine(bool ok, String text) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(
              ok ? Icons.check_circle : Icons.cancel,
              color: ok ? DriverApp.logoGreen : Colors.red.shade700,
              size: 16,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: DriverApp.blackText,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: allOk ? DriverApp.logoGreen : Colors.orange.shade700,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.mlCheckTitle,
            style: const TextStyle(
              color: DriverApp.blackText,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          checkLine(vehicleOk, vehicleOk ? s.mlVehicleOk : s.mlVehicleFail),
          checkLine(
            plateOk,
            plateOk
                ? s.t(
                    'Number plate matched (${ml?.detectedPlate ?? trip.vehicleNumber})',
                    'நம்பர் பிளேட் பொருந்தியது (${ml?.detectedPlate ?? trip.vehicleNumber})',
                  )
                : s.t(
                    'Number plate ${trip.vehicleNumber} not matched yet',
                    'நம்பர் பிளேட் ${trip.vehicleNumber} இன்னும் பொருந்தவில்லை',
                  ),
          ),
          checkLine(
            liveOk,
            liveOk
                ? s.t(
                    'Live physical vehicle confirmed (Anti-spoof passed)',
                    'நேரடி வாகனம் உறுதி செய்யப்பட்டது',
                  )
                : (ml?.spoofReason ?? s.antiSpoofActive),
          ),
          checkLine(locationOk, locationOk ? s.mlLocationOk : s.mlLocationFail),
          if (ml != null && ml.detectedLabels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'ML: ${ml.detectedLabels.join(', ')}',
              style: const TextStyle(
                fontSize: 11.5,
                color: DriverApp.subtleLabel,
              ),
            ),
          ] else if (trip.mlLabels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'ML: ${trip.mlLabels}',
              style: const TextStyle(
                fontSize: 11.5,
                color: DriverApp.subtleLabel,
              ),
            ),
          ],
          if (store.lastSamplePhotoBytes != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                store.lastSamplePhotoBytes!,
                height: 110,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
