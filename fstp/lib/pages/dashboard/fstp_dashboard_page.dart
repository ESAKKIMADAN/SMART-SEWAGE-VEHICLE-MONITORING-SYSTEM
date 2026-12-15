import 'package:flutter/material.dart';

import '../../core/theme/fstp_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/fstp_store.dart';
import '../../widgets/fstp_widgets.dart';
import '../intake/plate_scan_page.dart';
import '../verification/disposal_verification_page.dart';

/// Gate home: today's numbers, the Admin-set amount, and the big
/// "Scan number plate" button.
class FstpDashboardPage extends StatelessWidget {
  const FstpDashboardPage({super.key, required this.store});

  final FstpStore store;

  void _startScan(BuildContext context, {bool manual = false}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PlateScanPage(store: store, startManual: manual),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final site = store.site!;
    final session = store.session!;
    final open = store.openVisits;

    return RefreshIndicator(
      onRefresh: () => store.refreshAll(silent: true),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Site card ---------------------------------------------------------
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: FstpColors.lightGreenCard,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.water_drop_outlined,
                        color: FstpColors.logoGreen),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          site.name,
                          style: const TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          site.address,
                          style: const TextStyle(
                              fontSize: 12.5, color: FstpColors.subtleLabel),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Security: ${session.displayName}  •  ${session.loginId}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (store.isDemo) ...[
            const InfoBanner(
              tone: PillTone.warning,
              title: 'DEMO MODE',
              text: 'Test data and TEST payments. No real money moves.',
            ),
            const SizedBox(height: 12),
          ],
          if (store.pendingSyncCount > 0) ...[
            InfoBanner(
              tone: PillTone.warning,
              title: 'Waiting for network',
              text: '${store.pendingSyncCount} arrival(s) are saved on this '
                  'phone and will upload automatically.',
            ),
            const SizedBox(height: 12),
          ],

          // Amount (set by Admin) -----------------------------------------------
          AmountCard(
            amountPaise: store.currentAmountPaise,
            isTest: store.testMode,
            footnote: store.amountIsFallback
                ? 'Admin has not set an amount yet - default test amount.'
                : 'Set by Admin${site.tariffUpdatedAt != null ? ' • updated ${Fmt.date(site.tariffUpdatedAt)}' : ''}. '
                    'Drivers pay exactly this.',
          ),
          if (store.currentAmountPaise == null) ...[
            const SizedBox(height: 10),
            const InfoBanner(
              tone: PillTone.critical,
              title: 'Amount not set',
              text: 'The Panchayat Admin has not set the payment amount for '
                  'this FSTP. Payments are blocked until it is set.',
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store.tariffCheckedAt == null
                        ? 'Amount not checked yet'
                        : 'Amount checked at ${Fmt.time(store.tariffCheckedAt)}',
                    style: const TextStyle(
                        fontSize: 11.5, color: FstpColors.subtleLabel),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => store.refreshSite(),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh amount'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // KPIs ----------------------------------------------------------------
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.9,
            children: [
              _Kpi(
                icon: Icons.local_shipping_outlined,
                label: 'Vehicles today',
                value: '${store.todayVisits.length}',
                color: FstpColors.infoBlue,
              ),
              _Kpi(
                icon: Icons.check_circle_outline,
                label: 'Completed',
                value: '${store.todayCompleted}',
                color: FstpColors.successGreen,
              ),
              _Kpi(
                icon: Icons.currency_rupee,
                label: 'Collected today',
                value: Fmt.rupees(store.todayCollectedPaise),
                color: FstpColors.navyHighlight,
              ),
              _Kpi(
                icon: Icons.hourglass_bottom,
                label: 'Open visits',
                value: '${open.length}',
                color: FstpColors.warningOrange,
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Actions -----------------------------------------------------------------
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 60)),
            onPressed: site.isOperational ? () => _startScan(context) : null,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan vehicle number plate',
                style: TextStyle(fontSize: 16)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed:
                site.isOperational ? () => _startScan(context, manual: true) : null,
            icon: const Icon(Icons.keyboard_alt_outlined),
            label: const Text('Type the number instead'),
          ),
          if (!site.isOperational) ...[
            const SizedBox(height: 10),
            const InfoBanner(
              tone: PillTone.critical,
              text: 'This FSTP is marked non-operational by Admin.',
            ),
          ],

          // Open visits ---------------------------------------------------------------
          if (open.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text(
              'Open visits - tap to continue',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final v in open)
              VisitTile(
                visit: v,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) =>
                      PaymentVerificationPage(store: store, visitId: v.id),
                )),
              ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FstpColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5, color: FstpColors.subtleLabel),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
