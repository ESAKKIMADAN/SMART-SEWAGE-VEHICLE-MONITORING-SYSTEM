import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

enum BadgeTone { success, warning, critical, info, neutral }

/// Compact status pill with semantic government-dashboard colors.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      BadgeTone.success => (AppTheme.successGreen, AppTheme.successGreenBg),
      BadgeTone.warning => (AppTheme.warningOrange, AppTheme.warningOrangeBg),
      BadgeTone.critical => (AppTheme.criticalRed, AppTheme.criticalRedBg),
      BadgeTone.info => (AppTheme.infoBlue, AppTheme.infoBlueBg),
      BadgeTone.neutral => (AppTheme.neutralSlate, AppTheme.neutralSlateBg),
    };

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
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
