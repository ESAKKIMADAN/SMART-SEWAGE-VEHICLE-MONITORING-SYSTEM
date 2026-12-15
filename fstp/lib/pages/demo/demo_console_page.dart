import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fstp_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/fstp_model.dart';
import '../../models/payment_model.dart';
import '../../services/fstp_store.dart';
import '../../services/local_fstp_repository.dart';
import '../../widgets/fstp_widgets.dart';

/// DEMO ONLY. Stands in for the Admin portal and the Driver app so the whole
/// loop can be verified from this one app:
///
///   Admin sets the amount  ->  FSTP shows exactly that amount
///   FSTP takes payment     ->  Admin ledger shows it, Driver trip closes
///
/// This page does not exist in a live (Supabase) build.
class DemoConsolePage extends StatefulWidget {
  const DemoConsolePage({super.key, required this.store, required this.repo});

  final FstpStore store;
  final LocalFstpRepository repo;

  @override
  State<DemoConsolePage> createState() => _DemoConsolePageState();
}

class _DemoConsolePageState extends State<DemoConsolePage> {
  final _amountCtrl = TextEditingController();
  int _tab = 0;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _setTariff(FstpSite site, int? rupees) async {
    await widget.repo.adminSetTariff(
      site.id,
      rupees == null ? null : rupees * 100,
    );
    if (!mounted) return;
    setState(() {});
    showSnack(
      context,
      rupees == null
          ? 'Admin cleared the amount for ${site.name}.'
          : 'Admin set Rs $rupees for ${site.name}. The FSTP app picks it up '
              'within 20 seconds (or tap "Refresh amount").',
    );
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
            'All demo visits, payments and logs are erased and the sample '
            'vehicles, trips and amounts are restored.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: FstpColors.criticalRed,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.repo.resetDemoData();
    await widget.store.signOut();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demo console')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const InfoBanner(
            tone: PillTone.warning,
            title: 'DEMO ONLY',
            text: 'Simulates the Admin portal and the Driver app. Not part of '
                'the live app.',
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Admin amount')),
              ButtonSegment(value: 1, label: Text('Admin ledger')),
              ButtonSegment(value: 2, label: Text('Driver trips')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
          const SizedBox(height: 14),
          if (_tab == 0) ..._tariffTab(),
          if (_tab == 1) ..._ledgerTab(),
          if (_tab == 2) ..._tripsTab(),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _reset,
            style: OutlinedButton.styleFrom(
                foregroundColor: FstpColors.criticalRed),
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset all demo data'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- tariff
  List<Widget> _tariffTab() {
    return [
      const Text(
        'Admin portal: "Set amount per visit" for each FSTP. The guard can '
        'never change it.',
        style: TextStyle(fontSize: 12.5, color: FstpColors.subtleLabel),
      ),
      const SizedBox(height: 10),
      for (final s in widget.repo.demoSites)
        SectionCard(
          title: s.name,
          trailing: Text(
            s.tariffPaise == null ? 'Not set' : Fmt.rupees(s.tariffPaise!),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s.loginId}  •  ${s.id}',
                  style: const TextStyle(
                      fontSize: 12, color: FstpColors.subtleLabel)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final r in const [200, 250, 300, 500])
                    ChoiceChip(
                      label: Text('Rs $r'),
                      selected: s.tariffPaise == r * 100,
                      onSelected: (_) => _setTariff(s, r),
                    ),
                  ActionChip(
                    label: const Text('Clear'),
                    onPressed: () => _setTariff(s, null),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Custom amount (Rs)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 18)),
                    onPressed: () {
                      final n = int.tryParse(_amountCtrl.text.trim());
                      if (n == null || n <= 0) {
                        showSnack(context, 'Enter an amount above 0.',
                            error: true);
                        return;
                      }
                      _setTariff(s, n);
                      _amountCtrl.clear();
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
    ];
  }

  // --------------------------------------------------------------- ledger
  List<Widget> _ledgerTab() {
    final rows = widget.repo.adminLedger();
    final paid = rows
        .where((r) => r.state == PaymentState.paid)
        .fold<int>(0, (s, r) => s + r.amountPaise);
    return [
      const Text(
        'Admin portal: "Payment details" - what Admin sees for every FSTP '
        'payment.',
        style: TextStyle(fontSize: 12.5, color: FstpColors.subtleLabel),
      ),
      const SizedBox(height: 10),
      AmountCard(
        amountPaise: paid,
        caption: 'Total paid (all FSTPs)',
        footnote: '${rows.length} payment record(s)',
        isTest: true,
        compact: true,
      ),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        const EmptyStateBox('No payments yet. Take a payment in the FSTP app.')
      else
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(r.vehicleNumber,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15)),
                        ),
                        StatusPill(
                          label: r.state.label,
                          tone: toneForPayment(r.state),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    KeyValueRow(label: 'Amount', value: Fmt.rupees(r.amountPaise), bold: true),
                    KeyValueRow(label: 'Trip', value: r.tripCode),
                    KeyValueRow(label: 'FSTP', value: r.fstpName),
                    KeyValueRow(label: 'Method', value: r.method),
                    KeyValueRow(label: 'Reference', value: r.reference),
                    KeyValueRow(label: 'Time', value: Fmt.dateTime(r.time)),
                  ],
                ),
              ),
            ),
          ),
    ];
  }

  // ---------------------------------------------------------------- trips
  List<Widget> _tripsTab() {
    final trips = widget.repo.demoTrips;
    return [
      const Text(
        'Driver app: each driver\'s trip. When the FSTP payment succeeds the '
        'trip becomes "completed" - the driver\'s app closes by itself.',
        style: TextStyle(fontSize: 12.5, color: FstpColors.subtleLabel),
      ),
      const SizedBox(height: 10),
      for (final t in trips)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              leading: Icon(
                t.isClosed ? Icons.check_circle : Icons.local_shipping_outlined,
                color: t.isClosed ? FstpColors.successGreen : FstpColors.logoGreen,
              ),
              title: Text('${t.vehicleNumber}  •  ${t.tripCode}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Driver: ${t.driverName}'),
              trailing: StatusPill(
                label: t.isClosed ? 'Closed' : t.status,
                tone: t.isClosed ? PillTone.success : PillTone.info,
              ),
            ),
          ),
        ),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: () => setState(() {}),
        icon: const Icon(Icons.refresh),
        label: const Text('Refresh'),
      ),
    ];
  }
}

class EmptyStateBox extends StatelessWidget {
  const EmptyStateBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FstpColors.cardBorder),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: FstpColors.subtleLabel)),
      );
}
