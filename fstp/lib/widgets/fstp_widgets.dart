import 'package:flutter/material.dart';

import '../core/theme/fstp_theme.dart';
import '../core/utils/formatters.dart';
import '../models/payment_model.dart';
import '../models/visit_model.dart';

/// On a laptop browser the app is shown inside a phone-sized frame so the demo
/// looks and behaves like the real phone app. On a real phone it fills the
/// screen.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width < 700) return child;

    final frameHeight = mq.size.height > 940 ? 900.0 : mq.size.height - 32;
    const frameWidth = 430.0;
    final inner = Size(frameWidth - 16, frameHeight - 16);

    return ColoredBox(
      color: const Color(0xFFE3EAE5),
      child: Center(
        child: Container(
          width: frameWidth,
          height: frameHeight,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(42),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: MediaQuery(
              data: mq.copyWith(size: inner),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class FstpLogo extends StatelessWidget {
  const FstpLogo({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/tn_logo.png',
      height: size,
      width: size,
      errorBuilder: (_, _, _) => Icon(
        Icons.account_balance_outlined,
        size: size,
        color: FstpColors.logoGreen,
      ),
    );
  }
}

enum PillTone { success, warning, critical, info, neutral }

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.tone});

  final String label;
  final PillTone tone;

  static (Color, Color) colors(PillTone tone) => switch (tone) {
        PillTone.success => (FstpColors.successGreen, FstpColors.successGreenBg),
        PillTone.warning => (FstpColors.warningOrange, FstpColors.warningOrangeBg),
        PillTone.critical => (FstpColors.criticalRed, FstpColors.criticalRedBg),
        PillTone.info => (FstpColors.infoBlue, FstpColors.infoBlueBg),
        PillTone.neutral => (FstpColors.neutralSlate, FstpColors.neutralSlateBg),
      };

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = colors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

PillTone toneForVisit(VisitStatus s) => switch (s) {
      VisitStatus.arrived => PillTone.info,
      VisitStatus.paymentPending => PillTone.warning,
      VisitStatus.paymentFailed => PillTone.critical,
      VisitStatus.paid => PillTone.success,
      VisitStatus.completed => PillTone.success,
      VisitStatus.cancelled => PillTone.neutral,
    };

PillTone toneForPayment(PaymentState s) => switch (s) {
      PaymentState.notStarted => PillTone.neutral,
      PaymentState.pending => PillTone.warning,
      PaymentState.paid => PillTone.success,
      PaymentState.failed => PillTone.critical,
    };

/// White rounded card with a bold title (same look as the Driver app).
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Card(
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
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: FstpColors.blackText,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: FstpColors.subtleLabel,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: valueColor ?? FstpColors.blackText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.text,
    this.tone = PillTone.info,
    this.icon,
    this.title,
  });

  final String text;
  final String? title;
  final PillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = StatusPill.colors(tone);
    final ic = icon ??
        switch (tone) {
          PillTone.success => Icons.check_circle_outline,
          PillTone.warning => Icons.warning_amber_rounded,
          PillTone.critical => Icons.block,
          PillTone.info => Icons.info_outline,
          PillTone.neutral => Icons.info_outline,
        };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ic, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      title!,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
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

/// Big navy card showing the Admin-set amount. The guard cannot edit it.
class AmountCard extends StatelessWidget {
  const AmountCard({
    super.key,
    required this.amountPaise,
    this.caption = 'Amount to pay per visit',
    this.footnote = 'Set by Admin. Cannot be changed here.',
    this.isTest = false,
    this.compact = false,
  });

  final int? amountPaise;
  final String caption;
  final String footnote;
  final bool isTest;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [FstpColors.navy, FstpColors.navyHighlight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caption,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  amountPaise == null ? 'Not set' : Fmt.rupees(amountPaise!),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 28 : 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.lock_outline,
                        size: 14, color: Colors.white.withValues(alpha: 0.78)),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        footnote,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isTest)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: FstpColors.warningOrange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'TEST',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message = '',
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: FstpColors.lightGreenCard,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: FstpColors.logoGreen),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: FstpColors.subtleLabel,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A visit row used in dashboard / visits / history lists.
class VisitTile extends StatelessWidget {
  const VisitTile({super.key, required this.visit, required this.onTap});

  final Visit visit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: FstpColors.lightGreenCard,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.local_shipping_outlined,
                    color: FstpColors.logoGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.vehicleNumber,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${visit.driverName.isEmpty ? 'Driver -' : visit.driverName}'
                        '  •  ${Fmt.time(visit.reachTime)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: FstpColors.subtleLabel,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        visit.id,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: FstpColors.subtleLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusPill(
                      label: visit.status.label,
                      tone: toneForVisit(visit.status),
                    ),
                    if (visit.amountPaise != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        Fmt.rupees(visit.amountPaise!),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks the guard for a reason (cancelling a visit). Returns null if dismissed.
Future<String?> showReasonDialog(
  BuildContext context, {
  required String title,
  required String message,
  required List<String> presets,
  String confirmLabel = 'Confirm',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ReasonDialog(
      title: title,
      message: message,
      presets: presets,
      confirmLabel: confirmLabel,
    ),
  );
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.message,
    required this.presets,
    required this.confirmLabel,
  });

  final String title;
  final String message;
  final List<String> presets;
  final String confirmLabel;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _ctrl.text.trim();
    if (text.length < 3) {
      setState(() => _error = 'A reason is required.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message,
                style: const TextStyle(color: FstpColors.subtleLabel)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in widget.presets)
                  ActionChip(
                    label: Text(p, style: const TextStyle(fontSize: 12)),
                    onPressed: () => setState(() {
                      _ctrl.text = p;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _ctrl,
              minLines: 2,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Reason (required)',
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            backgroundColor: FstpColors.criticalRed,
          ),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? FstpColors.criticalRed : FstpColors.blackText,
      duration: Duration(seconds: error ? 5 : 3),
    ),
  );
}
