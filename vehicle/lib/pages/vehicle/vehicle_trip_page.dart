import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/disposal_location_model.dart';
import '../../models/trip_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Developer 2 Steps 2-8: New Trip, Start Journey, Pickup & Loading, Go to FSTP,
/// At Gate, Payment Status (read-only), and End Trip (locked until Paid).
class VehicleTripPage extends StatefulWidget {
  const VehicleTripPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<VehicleTripPage> createState() => _VehicleTripPageState();
}

class _VehicleTripPageState extends State<VehicleTripPage> {
  final _pickupCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String? _selectedFstpId;

  @override
  void dispose() {
    _pickupCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _openFstpNavigation(DisposalLocationModel fstp) async {
    final navUri = Uri.parse(
      'google.navigation:q=${fstp.latitude},${fstp.longitude}&mode=d',
    );
    if (await canLaunchUrl(navUri)) {
      await launchUrl(navUri, mode: LaunchMode.externalApplication);
      return;
    }
    final webUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${fstp.latitude},${fstp.longitude}&travelmode=driving',
    );
    await launchUrl(webUri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final vehicle = store.vehicle;
    final driver = store.driver;
    final trip = store.activeTrip;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Step 1 header: Vehicle number and driver name
        SectionCard(
          title: 'Vehicle & Driver',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    vehicle?.registrationNumber ?? 'No Vehicle',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  StatusChip(
                    label: store.isTrackingLive ? 'GPS LIVE' : 'GPS IDLE',
                    color: store.isTrackingLive
                        ? const Color(0xFF0B6E31)
                        : Colors.blueGrey,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Driver: ${driver?.name ?? '-'}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              if (store.pendingSyncCount > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Offline GPS/Updates queued: ${store.pendingSyncCount}',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (store.gpsWarning != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade400),
            ),
            child: Row(
              children: [
                const Icon(Icons.gps_off, color: Colors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    store.gpsWarning!,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (trip == null)
          _buildNewTripCard(store)
        else
          _buildActiveTripCard(store, trip),
      ],
    );
  }

  Widget _buildNewTripCard(DriverStore store) {
    final fstps = store.disposalLocations.values.toList();
    final selectedId = _selectedFstpId ??
        (fstps.isNotEmpty ? fstps.first.id : null);

    return SectionCard(
      title: 'New Trip',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _pickupCtrl,
            decoration: const InputDecoration(
              labelText: 'Pickup Address',
              hintText: 'Enter customer address',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Customer Phone',
              hintText: '10-digit mobile number',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select FSTP',
              prefixIcon: Icon(Icons.factory_outlined),
              border: OutlineInputBorder(),
            ),
            items: fstps
                .map(
                  (f) => DropdownMenuItem(
                    value: f.id,
                    child: Text(f.name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedFstpId = v),
          ),
          if (store.errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              store.errorMessage!,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0B6E31),
              ),
              onPressed: store.isBusy || selectedId == null
                  ? null
                  : () async {
                      final ok = await store.createAndStartTrip(
                        pickupAddress: _pickupCtrl.text,
                        customerPhone: _phoneCtrl.text,
                        disposalLocationId: selectedId,
                      );
                      if (ok && mounted) {
                        _pickupCtrl.clear();
                        _phoneCtrl.clear();
                      }
                    },
              icon: const Icon(Icons.play_arrow_rounded, size: 26),
              label: const Text(
                'Start',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTripCard(DriverStore store, TripModel trip) {
    final fstp = store.disposalLocations[trip.disposalLocationId];
    final paymentColor = trip.isPaid
        ? const Color(0xFF0B6E31)
        : (trip.status == TripStatus.paymentFailed
            ? Colors.red
            : Colors.orange);

    return SectionCard(
      title: 'Active Trip • ${trip.tripCode}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Current Stage',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              StatusChip(
                label: trip.status.label,
                color: const Color(0xFF0B6E31),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Pickup: ${trip.collectionAddress}'),
          Text('Customer Phone: ${trip.customerPhone}'),
          Text('FSTP: ${trip.disposalLocationName}'),
          const SizedBox(height: 16),

          // Step 4: Single Collected button when waste is collected
          if (trip.status == TripStatus.journeyStarted ||
              trip.status == TripStatus.atPickup ||
              trip.status == TripStatus.loading ||
              trip.status == TripStatus.pickupCompleted)
            _largeButton(
              label: 'Collected',
              icon: Icons.check_circle_outline,
              onPressed: () async {
                final ok = await store.advanceTripStatus(
                  TripStatus.enRouteToFstp,
                );
                if (ok && fstp != null) {
                  await _openFstpNavigation(fstp);
                }
              },
            ),

          // Step 5 & 6: En route to FSTP -> Navigate + Finish & Scan (FSTP QR)
          if (trip.status == TripStatus.enRouteToFstp) ...[
            if (fstp != null) ...[
              _largeButton(
                label: 'Navigate to FSTP',
                icon: Icons.navigation,
                color: Colors.blueGrey.shade700,
                onPressed: () => _openFstpNavigation(fstp),
              ),
              const SizedBox(height: 10),
            ],
            _largeButton(
              label: 'Finish & Scan',
              icon: Icons.qr_code_scanner,
              onPressed: store.isBusy
                  ? null
                  : () => _showFstpQrScanDialog(store, trip),
            ),
          ],

          // Step 7 & 8: At FSTP / Sample Payment Gateway / Finish
          if (trip.status == TripStatus.atFstp ||
              trip.status == TripStatus.paymentPending ||
              trip.status == TripStatus.paymentFailed ||
              trip.status == TripStatus.paymentSuccess) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: paymentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: paymentColor.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment Status: ${trip.isPaid ? 'Paid' : trip.paymentStatus}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: paymentColor,
                    ),
                  ),
                  Text(
                    'Amount: Rs. ${(trip.amount > 0 ? trip.amount : 500).toStringAsFixed(0)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!trip.isPaid) ...[
              _largeButton(
                label: 'Open Payment Gateway',
                icon: Icons.payment,
                color: Colors.deepPurple,
                onPressed: store.isBusy
                    ? null
                    : () => _showSamplePaymentGateway(store, trip),
              ),
              const SizedBox(height: 10),
            ],
            _largeButton(
              label: 'Finish',
              icon: Icons.done_all,
              color: const Color(0xFF0B6E31),
              onPressed: trip.isPaid
                  ? () => store.advanceTripStatus(TripStatus.completed)
                  : null,
            ),
            if (!trip.isPaid)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Finish is locked until payment is marked Paid.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
          ],

          if (store.errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              store.errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showFstpQrScanDialog(
    DriverStore store,
    TripModel trip,
  ) async {
    final qrCtrl = TextEditingController(
      text: 'FSTP-${trip.disposalLocationId}',
    );
    final scanned = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scan FSTP Security QR'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Scan the QR code shown by FSTP security at the disposal gate.',
            ),
            const SizedBox(height: 12),
            Container(
              height: 110,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_2, size: 56, color: Color(0xFF0B6E31)),
                  SizedBox(height: 4),
                  Text('FSTP Gate QR Ready', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: qrCtrl,
              decoration: const InputDecoration(
                labelText: 'FSTP QR Code',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Verify QR'),
          ),
        ],
      ),
    );
    qrCtrl.dispose();

    if (scanned == true && mounted) {
      final ok = await store.advanceTripStatus(TripStatus.atFstp);
      if (ok && mounted) {
        final updatedTrip = store.activeTrip ?? trip;
        await _showSamplePaymentGateway(store, updatedTrip);
      }
    }
  }

  Future<void> _showSamplePaymentGateway(
    DriverStore store,
    TripModel trip,
  ) async {
    final amount = trip.amount > 0 ? trip.amount : 500.0;
    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Sample Payment Gateway'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Demo / Sample Gateway (Not connected to live bank)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.deepPurple,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Trip: ${trip.tripCode}'),
            Text('FSTP: ${trip.disposalLocationName}'),
            const SizedBox(height: 8),
            Text(
              'Amount: Rs. ${amount.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0B6E31),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.check_circle),
            label: const Text('Paid'),
          ),
        ],
      ),
    );

    if (paid == true && mounted) {
      await store.advanceTripStatus(TripStatus.paymentSuccess);
    }
  }

  Widget _largeButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    Color color = const Color(0xFF0B6E31),
  }) {
    return SizedBox(
      height: 56,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: color),
        onPressed: onPressed,
        icon: Icon(icon, size: 24),
        label: Text(
          label,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
