import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../services/driver_store.dart';

/// Top-right corner language toggle allowing ONLY Tamil and English.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final isTamil = store.language == AppLanguage.tamil;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SegmentedButton<AppLanguage>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          ),
        ),
        segments: const [
          ButtonSegment<AppLanguage>(
            value: AppLanguage.tamil,
            label: Text('தமிழ்', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          ButtonSegment<AppLanguage>(
            value: AppLanguage.english,
            label: Text('EN', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
        selected: {isTamil ? AppLanguage.tamil : AppLanguage.english},
        onSelectionChanged: (selection) {
          if (selection.isNotEmpty) {
            store.setLanguage(selection.first);
          }
        },
      ),
    );
  }
}

/// Official Chengalpattu / Government of Tamil Nadu header banner.
class GovernmentBanner extends StatelessWidget {
  const GovernmentBanner({super.key, required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.teal.shade800,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.account_balance, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.govTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  strings.districtTitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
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

/// Simple padded card container with optional header title.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const Divider(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

/// Consistent key-value line used across driver info cards.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill chip for statuses and compliance flags.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Simple status bar showing pending offline items (if any) and feedback messages.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final pending = store.pendingSyncCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (pending > 0)
          Container(
            width: double.infinity,
            color: Colors.amber.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.sync_problem, size: 16, color: Colors.orange),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.pendingSync(pending),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed:
                      store.isBusy ? null : () => store.syncPendingQueue(),
                  child: Text(s.sendNow),
                ),
              ],
            ),
          ),
        if (store.errorMessage != null)
          MaterialBanner(
            backgroundColor: Colors.red.shade50,
            content: Text(
              store.errorMessage!,
              style: TextStyle(color: Colors.red.shade900),
            ),
            actions: [
              TextButton(
                onPressed: store.clearMessages,
                child: Text(s.dismiss),
              ),
            ],
          ),
        if (store.errorMessage == null && store.statusMessage != null)
          Container(
            width: double.infinity,
            color: Colors.teal.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store.statusMessage!,
                    style: TextStyle(fontSize: 12, color: Colors.teal.shade900),
                  ),
                ),
                InkWell(
                  onTap: store.clearMessages,
                  child: const Icon(Icons.close, size: 16),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String formatDateTime(DateTime? dt) {
  if (dt == null) return '-';
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}
