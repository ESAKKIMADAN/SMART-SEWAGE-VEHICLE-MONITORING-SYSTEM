import 'package:flutter/material.dart';

import 'pages/auth/driver_login_page.dart';
import 'pages/home/driver_home_shell.dart';
import 'services/driver_store.dart';

/// Root Material 3 widget with a clean White + Very Light Green + Black Text
/// palette matched to the Tamil Nadu Government emblem.
class DriverApp extends StatelessWidget {
  const DriverApp({super.key, required this.store});

  final DriverStore store;

  // Clean black & neutral text colors (no all-green text).
  static const Color blackText = Color(0xFF111827);
  static const Color subtleLabel = Color(0xFF6B7280);

  // Tamil Nadu emblem green + very light green card surface.
  static const Color logoGreen = Color(0xFF0B6E31);
  static const Color lightGreenCard = Color(0xFFE8F5EC);
  static const Color lightGreenBorder = Color(0xFFCDE7D5);
  static const Color surfaceBg = Color(0xFFF8F9FA);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chengalpattu Driver App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Google Sans',
        scaffoldBackgroundColor: surfaceBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: logoGreen,
          primary: logoGreen,
          secondary: blackText,
          surface: Colors.white,
        ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: lightGreenCard,
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? logoGreen : subtleLabel,
            );
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? blackText : subtleLabel,
            );
          }),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: logoGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: blackText,
            side: const BorderSide(color: Color(0xFFD1D5DB)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
      ),
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          if (!store.isSignedIn) {
            return DriverLoginPage(store: store);
          }
          return DriverHomeShell(store: store);
        },
      ),
    );
  }
}
