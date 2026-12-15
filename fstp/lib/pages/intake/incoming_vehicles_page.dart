import 'package:flutter/material.dart';

import '../../core/theme/fstp_theme.dart';
import '../../models/visit_model.dart';
import '../../services/fstp_store.dart';
import '../../widgets/fstp_widgets.dart';
import '../verification/disposal_verification_page.dart';
import '../visits/visit_detail_page.dart';

/// Tab "Visits": vehicles currently at the gate (tap to continue the
/// payment) and what already finished today.
class IncomingVehiclesPage extends StatelessWidget {
  const IncomingVehiclesPage({super.key, required this.store});

  final FstpStore store;

  @override
  Widget build(BuildContext context) {
    final open = store.openVisits;
    final doneToday = store.todayVisits.where((v) => !v.isOpen).toList();

    if (open.isEmpty && doneToday.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => store.refreshAll(silent: true),
        child: ListView(
          children: const [
            SizedBox(height: 120),
            EmptyState(
              icon: Icons.local_shipping_outlined,
              title: 'No vehicles yet today',
              message: 'Scan a number plate on the Gate tab to start a visit.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => store.refreshAll(silent: true),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Header('At the gate (${open.length})'),
          if (open.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'No open visits.',
                style: TextStyle(color: FstpColors.subtleLabel),
              ),
            ),
          for (final v in open)
            VisitTile(
              visit: v,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) =>
                    PaymentVerificationPage(store: store, visitId: v.id),
              )),
            ),
          if (doneToday.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Header('Finished today (${doneToday.length})'),
            for (final v in doneToday)
              VisitTile(
                visit: v,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => VisitDetailPage(store: store, visitId: v.id),
                )),
              ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      );
}

/// Used by tests / other pages: is this visit still waiting at the gate.
bool isAtGate(Visit v) => v.isOpen;
