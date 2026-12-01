import 'package:material_ui/material_ui.dart';

/// Same palette as the Panchayat Admin portal so both sites look like one product.
class AppTheme {
  AppTheme._();

  static const navy = Color(0xFF0F223D);
  static const navyHighlight = Color(0xFF1B3A63);
  static const primary = Color(0xFF1565C0);
  static const pageBg = Color(0xFFF5F7FA);
  static const border = Color(0xFFE2E8F0);

  static const green = Color(0xFF1B873F);
  static const greenBg = Color(0xFFEAF7EE);
  static const orange = Color(0xFFD97706);
  static const orangeBg = Color(0xFFFEF3C7);
  static const red = Color(0xFFC62828);
  static const redBg = Color(0xFFFDECEC);
  static const blue = Color(0xFF0277BD);
  static const blueBg = Color(0xFFE1F5FE);
  static const slate = Color(0xFF475569);
  static const slateBg = Color(0xFFF1F5F9);

  static const textPrimary = Color(0xFF0F172A);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: primary, primary: primary, error: red);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: pageBg,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
    );
  }
}
