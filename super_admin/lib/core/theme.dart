import 'package:material_ui/material_ui.dart';

/// Matches the Vehicle App's White + Very Light Green + Black Text +
/// Tamil Nadu Government Emblem palette & Google Sans typography.
class AppTheme {
  AppTheme._();

  static const logoGreen = Color(0xFF0B6E31);
  static const lightGreenCard = Color(0xFFE8F5EC);
  static const lightGreenBorder = Color(0xFFCDE7D5);
  static const surfaceBg = Color(0xFFF8F9FA);
  static const blackText = Color(0xFF111827);
  static const subtleLabel = Color(0xFF6B7280);
  static const cardBorder = Color(0xFFE5E7EB);

  // Clean light surface tokens preserved for all existing Collector pages
  static const navy = Colors.white;
  static const navyHighlight = lightGreenCard;
  static const primary = logoGreen;
  static const pageBg = surfaceBg;
  static const border = cardBorder;

  static const green = logoGreen;
  static const greenBg = lightGreenCard;
  static const orange = Color(0xFFD97706);
  static const orangeBg = Color(0xFFFEF3C7);
  static const red = Color(0xFFC62828);
  static const redBg = Color(0xFFFDECEC);
  static const blue = Color(0xFF0277BD);
  static const blueBg = Color(0xFFE1F5FE);
  static const slate = subtleLabel;
  static const slateBg = Color(0xFFF3F4F6);

  static const textPrimary = blackText;

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: logoGreen,
      primary: logoGreen,
      secondary: blackText,
      surface: Colors.white,
      error: red,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Google Sans',
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: blackText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: logoGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: logoGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: blackText,
          side: const BorderSide(color: Color(0xFFD1D5DB)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: cardBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
