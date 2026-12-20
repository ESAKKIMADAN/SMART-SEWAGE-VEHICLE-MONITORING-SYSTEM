import 'package:flutter/material.dart';

/// Colours shared with the other SSVMS apps.
///
/// * Brand (green / black / white, Tamil Nadu emblem) = Driver app + unified gate.
/// * Semantic status colours + navy accent = Admin portal.
///
/// Change the look of the whole FSTP app from this one file.
class FstpColors {
  FstpColors._();

  // Brand (Driver app)
  static const Color logoGreen = Color(0xFF0B6E31);
  static const Color lightGreenCard = Color(0xFFE8F5EC);
  static const Color lightGreenBorder = Color(0xFFCDE7D5);
  static const Color blackText = Color(0xFF111827);
  static const Color subtleLabel = Color(0xFF6B7280);
  static const Color surfaceBg = Color(0xFFF8F9FA);
  static const Color cardBorder = Color(0xFFE5E7EB);

  // Admin portal accents + semantic colours
  static const Color navy = Color(0xFF0F223D);
  static const Color navyHighlight = Color(0xFF1B3A63);
  static const Color successGreen = Color(0xFF1B873F);
  static const Color successGreenBg = Color(0xFFEAF7EE);
  static const Color warningOrange = Color(0xFFD97706);
  static const Color warningOrangeBg = Color(0xFFFEF3C7);
  static const Color criticalRed = Color(0xFFC62828);
  static const Color criticalRedBg = Color(0xFFFDECEC);
  static const Color infoBlue = Color(0xFF0277BD);
  static const Color infoBlueBg = Color(0xFFE1F5FE);
  static const Color neutralSlate = Color(0xFF475569);
  static const Color neutralSlateBg = Color(0xFFF1F5F9);
}

class FstpTheme {
  FstpTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: FstpColors.logoGreen,
      primary: FstpColors.logoGreen,
      secondary: FstpColors.blackText,
      surface: Colors.white,
      error: FstpColors.criticalRed,
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Google Sans',
      colorScheme: scheme,
      scaffoldBackgroundColor: FstpColors.surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: FstpColors.blackText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: FstpColors.blackText,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: FstpColors.cardBorder),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: FstpColors.lightGreenCard,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? FstpColors.logoGreen : FstpColors.subtleLabel,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? FstpColors.blackText : FstpColors.subtleLabel,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FstpColors.logoGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FstpColors.blackText,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          side: const BorderSide(color: Color(0xFFD1D5DB)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: border(FstpColors.cardBorder),
        enabledBorder: border(const Color(0xFFD1D5DB)),
        focusedBorder: border(FstpColors.logoGreen, 1.8),
        errorBorder: border(FstpColors.criticalRed),
        focusedErrorBorder: border(FstpColors.criticalRed, 1.8),
        labelStyle: const TextStyle(color: FstpColors.subtleLabel),
      ),
      dividerTheme: const DividerThemeData(
        color: FstpColors.cardBorder,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: FstpColors.blackText,
        contentTextStyle: const TextStyle(
          fontFamily: 'Google Sans',
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
