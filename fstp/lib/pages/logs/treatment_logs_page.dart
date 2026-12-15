import 'package:flutter/material.dart';

import '../../core/theme/fstp_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/visit_model.dart';
import '../../services/fstp_store.dart';
import '../../widgets/fstp_widgets.dart';
import '../visits/visit_detail_page.dart';

/// Tab "History": every finished visit with its payment, plus the append-only
/// activity log (nothing in the log can be edited or deleted).
class TreatmentLogsPage extends StatefulWidget {
  const TreatmentLogsPage({super.key, required this.store});

  final FstpStore store;

  @override
  State<TreatmentLogsPage> createState() => _TreatmentLogsPageState();
}

class _TreatmentLogsPageState extends State<TreatmentLogsPage> {
  bool _showLog = false;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.receipt_long_outlined),
                  label: Text('Visits & payments'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.history),
                  label: Text('Activity log'),
                ),
              ],
              selected: {_showLog},
              onSelectionChanged: (s) => setState(() => _showLog = s.first),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => store.refreshAll(silent: true),
            child: _showLog ? _logList(store) : _visitList(store),
          ),
        ),
      ],
    );
  }

  Widget _visitList(FstpStore store) {
    final visits = store.visits.where((v) => !v.isOpen).toList()
      ..sort((a, b) => b.reachTime.compareTo(a.reachTime));
    final collected = visits
        .where((v) => v.status == VisitStatus.completed)
        .fold<int>(0, (s, v) => s + (v.amountPaise ?? 0));

    if (visits.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 100),
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No finished visits yet',
            message: 'Completed and cancelled visits appear here.',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AmountCard(
          amountPaise: collected,
          caption: 'Total collected (all finished visits)',
          footnote: '${visits.where((v) => v.status == VisitStatus.completed).length} completed visits',
          isTest: store.testMode,
          compact: true,
        ),
        const SizedBox(height: 14),
        for (final v in visits)
          VisitTile(
            visit: v,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => VisitDetailPage(store: store, visitId: v.id),
            )),
          ),
      ],
    );
  }

  Widget _logList(FstpStore store) {
    final logs = store.logs;
    if (logs.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 100),
          EmptyState(icon: Icons.history, title: 'No activity yet'),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: logs.length,
      itemBuilder: (context, i) => LogTile(log: logs[i]),
    );
  }
}

class LogTile extends StatelessWidget {
  const LogTile({super.key, required this.log});

  final VisitLog log;

  PillTone get _tone {
    final a = log.action;
    if (a.contains('FAILED') ||
        a.contains('BLOCKED') ||
        a.contains('CANCELLED') ||
        a.contains('REJECTED')) {
      return PillTone.critical;
    }
    if (a.contains('SUCCESS') || a == 'VISIT_COMPLETED' || a == 'ARRIVAL_SAVED') {
      return PillTone.success;
    }
    if (a.contains('PAYMENT') || a.contains('TARIFF') || a.contains('TEST')) {
      return PillTone.warning;
    }
    return PillTone.info;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusPill(label: log.action, tone: _tone),
                    ),
                  ),
                  Text(
                    Fmt.dateTime(log.createdAt),
                    style: const TextStyle(
                        fontSize: 11.5, color: FstpColors.subtleLabel),
                  ),
                ],
              ),
              if (log.details.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(log.details,
                    style: const TextStyle(fontSize: 13, height: 1.35)),
              ],
              if (log.visitId != null) ...[
                const SizedBox(height: 6),
                Text(
                  log.visitId!,
                  style: const TextStyle(
                      fontSize: 11.5, color: FstpColors.subtleLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
