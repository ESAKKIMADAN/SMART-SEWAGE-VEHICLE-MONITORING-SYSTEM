import 'package:flutter/material.dart';

/// Material 3 theme matched to the Vehicle App's White + Very Light Green +
/// Black Text + Tamil Nadu Government Emblem palette & Google Sans font.
class AppTheme {
  AppTheme._();

  // Vehicle App signature tokens
  static const Color logoGreen = Color(0xFF0B6E31);
  static const Color lightGreenCard = Color(0xFFE8F5EC);
  static const Color lightGreenBorder = Color(0xFFCDE7D5);
  static const Color surfaceBg = Color(0xFFF8F9FA);
  static const Color blackText = Color(0xFF111827);
  static const Color subtleLabel = Color(0xFF6B7280);
  static const Color cardBorder = Color(0xFFE5E7EB);

  // Semantic portal surface aliases preserved for existing pages
  static const Color navySidebar = Colors.white;
  static const Color navySidebarDark = Color(0xFFF8F9FA);
  static const Color navySidebarHighlight = lightGreenCard;

  static const Color primaryBlue = logoGreen;
  static const Color primaryBlueLight = lightGreenCard;

  static const Color mainBackground = Color(0xFFFFFFFF);
  static const Color contentSectionBg = surfaceBg;
  static const Color borderSubtle = cardBorder;

  // Semantic Status Colors
  static const Color successGreen = logoGreen;
  static const Color successGreenBg = lightGreenCard;

  static const Color warningOrange = Color(0xFFD97706);
  static const Color warningOrangeBg = Color(0xFFFEF3C7);

  static const Color criticalRed = Color(0xFFC62828);
  static const Color criticalRedBg = Color(0xFFFDECEC);

  static const Color infoBlue = Color(0xFF0277BD);
  static const Color infoBlueBg = Color(0xFFE1F5FE);

  static const Color neutralSlate = subtleLabel;
  static const Color neutralSlateBg = Color(0xFFF3F4F6);

  static const Color textPrimary = blackText;
  static const Color textSecondary = subtleLabel;

  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: logoGreen,
      brightness: Brightness.light,
      primary: logoGreen,
      secondary: blackText,
      surface: mainBackground,
      error: criticalRed,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Google Sans',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: blackText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: mainBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: cardBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: logoGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Google Sans',
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: logoGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Google Sans',
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: blackText,
          side: const BorderSide(color: Color(0xFFD1D5DB)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Google Sans',
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mainBackground,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: logoGreen, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: cardBorder,
        thickness: 1,
        space: 1,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: blackText,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: blackText,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 13.5,
          color: blackText,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 12,
          color: subtleLabel,
        ),
      ),
    );
  }
}
