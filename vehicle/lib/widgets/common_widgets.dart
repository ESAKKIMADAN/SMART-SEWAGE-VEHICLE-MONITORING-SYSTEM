import 'package:flutter/material.dart';

import '../app.dart';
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
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? DriverApp.logoGreen
                : const Color(0xFFF3F4F6);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? Colors.white
                : DriverApp.blackText;
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: Color(0xFFD1D5DB)),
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

/// Clean rounded white card container with black header and optional trailing.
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
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: DriverApp.blackText,
                        ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Clean key-value line with neutral grey label and crisp black value.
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
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                color: DriverApp.subtleLabel,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? DriverApp.blackText,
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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 4-step dotted horizontal progress stepper matched to the logo green.
class DottedTripStepper extends StatelessWidget {
  const DottedTripStepper({
    super.key,
    required this.currentStep,
  });

  /// 0 = Started, 1 = Client Done, 2 = Reached Release, 3 = Finished.
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const activeColor = DriverApp.logoGreen;
    const doneColor = DriverApp.blackText;
    const inactiveColor = Color(0xFFD1D5DB);

    return Row(
      children: List.generate(7, (index) {
        if (index.isOdd) {
          final stepBefore = index ~/ 2;
          final isDone = currentStep > stepBefore;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final count = (constraints.maxWidth / 7).floor().clamp(3, 18);
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      count,
                      (_) => Container(
                        width: 3,
                        height: 2,
                        decoration: BoxDecoration(
                          color: isDone ? activeColor : inactiveColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }

        final stepIndex = index ~/ 2;
        final isCompleted = currentStep > stepIndex;
        final isCurrent = currentStep == stepIndex;
        final circleBg = isCurrent
            ? activeColor
            : isCompleted
                ? doneColor
                : Colors.white;
        final borderCol = isCurrent
            ? activeColor
            : isCompleted
                ? doneColor
                : inactiveColor;

        return Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: circleBg,
            border: Border.all(color: borderCol, width: 2),
          ),
          child: Icon(
            isCompleted || isCurrent ? Icons.check : Icons.circle,
            size: isCompleted || isCurrent ? 13 : 6,
            color: (isCompleted || isCurrent) ? Colors.white : inactiveColor,
          ),
        );
      }),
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                      color: DriverApp.blackText,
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
            color: DriverApp.lightGreenCard,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store.statusMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: DriverApp.blackText,
                      fontWeight: FontWeight.w500,
                    ),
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
