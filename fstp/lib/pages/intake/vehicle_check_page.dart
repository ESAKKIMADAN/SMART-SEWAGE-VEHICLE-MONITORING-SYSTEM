import 'package:flutter/material.dart';

import '../../core/theme/fstp_theme.dart';
import '../../services/fstp_store.dart';
import '../../widgets/fstp_widgets.dart';
import '../verification/disposal_verification_page.dart';
import 'arrival_page.dart';

/// Step 3 - Vehicle details. Matches the plate with the registered vehicles.
/// Unregistered or deactivated vehicles are BLOCKED.
class VehicleCheckPage extends StatelessWidget {
  const VehicleCheckPage({super.key, required this.store, required this.check});

  final FstpStore store;
  final VehicleCheck check;

  @override
  Widget build(BuildContext context) {
    final v = check.vehicle;
    final blocked = check.blockReason;

    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _PlateBadge(text: check.plateDisplay),
          const SizedBox(height: 14),

          if (blocked != null) ...[
            InfoBanner(
              tone: PillTone.critical,
              title: 'ENTRY BLOCKED',
              text: blocked,
            ),
            const SizedBox(height: 14),
          ],

          if (v != null) ...[
            SectionCard(
              title: 'Vehicle',
              trailing: StatusPill(
                label: v.isDeactivated
                    ? 'Deactivated'
                    : v.inMaintenance
                        ? 'Maintenance'
                        : 'Registered',
                tone: v.isDeactivated
                    ? PillTone.critical
                    : v.inMaintenance
                        ? PillTone.warning
                        : PillTone.success,
              ),
              child: Column(
                children: [
                  KeyValueRow(label: 'Number', value: v.registrationNumber, bold: true),
                  KeyValueRow(label: 'Type', value: v.vehicleType),
                  KeyValueRow(
                    label: 'Capacity',
                    value: v.capacityLitres > 0 ? '${v.capacityLitres} L' : '-',
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'Owner & driver',
              child: Column(
                children: [
                  KeyValueRow(label: 'Owner', value: v.ownerName),
                  KeyValueRow(label: 'Owner phone', value: v.ownerPhone),
                  const Divider(height: 18),
                  KeyValueRow(label: 'Driver', value: v.driverName, bold: true),
                  KeyValueRow(label: 'Driver phone', value: v.driverPhone),
                ],
              ),
            ),
            if (v.inMaintenance && blocked == null) ...[
              const InfoBanner(
                tone: PillTone.warning,
                text: 'This vehicle is marked "maintenance" by Admin. '
                    'Confirm with the driver before accepting.',
              ),
              const SizedBox(height: 14),
            ],
            if (blocked == null)
              SectionCard(
                title: 'Driver app trip',
                child: check.trip != null
                    ? Column(
                        children: [
                          KeyValueRow(
                              label: 'Trip', value: check.trip!.tripCode, bold: true),
                          KeyValueRow(label: 'Trip status', value: check.trip!.status),
                          const SizedBox(height: 6),
                          const Text(
                            'This visit will be linked to the trip. After '
                            'payment the trip closes automatically in the '
                            'driver\'s app.',
                            style: TextStyle(
                                fontSize: 12.5, color: FstpColors.subtleLabel),
                          ),
                        ],
                      )
                    : const InfoBanner(
                        tone: PillTone.warning,
                        text: 'No active driver trip to this FSTP was found for '
                            'this vehicle. The visit can still be recorded '
                            'without a trip.',
                      ),
              ),
          ],

          if (!check.formatValid) ...[
            const InfoBanner(
              tone: PillTone.warning,
              text: 'The number is not in the usual plate format. Make sure it '
                  'was read correctly.',
            ),
            const SizedBox(height: 14),
          ],

          // Actions ------------------------------------------------------------
          if (blocked == null)
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 58)),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ArrivalPage(store: store, check: check),
              )),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continue to arrival'),
            ),
          if (check.openVisit != null) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => PaymentVerificationPage(
                    store: store,
                    visitId: check.openVisit!.id,
                  ),
                ),
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open the existing visit'),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
            label: Text(blocked == null ? 'Wrong number? Go back' : 'Back'),
          ),
        ],
      ),
    );
  }
}

/// Number plate look-alike so the guard can compare it with the real plate.
class _PlateBadge extends StatelessWidget {
  const _PlateBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: FstpColors.blackText, width: 2.5),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
