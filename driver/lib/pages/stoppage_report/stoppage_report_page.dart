import 'package:flutter/material.dart';

import '../../models/alert_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Feature 5b: Simple stoppage and problem reporting screen for drivers.
class StoppageReportPage extends StatefulWidget {
  const StoppageReportPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<StoppageReportPage> createState() => _StoppageReportPageState();
}

class _StoppageReportPageState extends State<StoppageReportPage> {
  AlertType _selectedType = AlertType.unexpectedStoppage;
  AlertSeverity _selectedSeverity = AlertSeverity.warning;
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    final ok = await widget.store.reportStoppageOrProblem(
      type: _selectedType,
      severity: _selectedSeverity,
      message: _messageController.text,
    );
    if (ok) {
      _messageController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: s.reportProblemTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<AlertType>(
                initialValue: _selectedType,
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
                onChanged: (value) {
                  if (value != null) setState(() => _selectedType = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AlertSeverity>(
                initialValue: _selectedSeverity,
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
                onChanged: (value) {
                  if (value != null) setState(() => _selectedSeverity = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _messageController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: s.writeDetails,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 46,
                child: FilledButton.icon(
                  onPressed: store.isBusy ? null : _submitReport,
                  icon: const Icon(Icons.report_problem),
                  label: Text(s.sendReport),
                ),
              ),
            ],
          ),
        ),
        SectionCard(
          title: '${s.sentReports} (${store.alerts.length})',
          child: store.alerts.isEmpty
              ? Text(s.t('No problems reported.', 'புகார்கள் எதுவும் இல்லை.'))
              : Column(
                  children: store.alerts.map((alert) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${s.alertTypeLabel(alert.type)} • ${s.severityLabel(alert.severity)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${alert.message}\n${formatDateTime(alert.createdAt)}',
                      ),
                      trailing: StatusChip(
                        label: alert.isResolved
                            ? s.t('Solved', 'தீர்க்கப்பட்டது')
                            : s.t('Sent', 'அனுப்பப்பட்டது'),
                        color: alert.isResolved ? Colors.green : Colors.orange,
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
