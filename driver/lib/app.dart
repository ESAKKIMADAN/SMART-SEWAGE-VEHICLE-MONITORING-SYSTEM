import 'package:flutter/material.dart';

import 'pages/auth/driver_login_page.dart';
import 'pages/home/driver_home_shell.dart';
import 'services/driver_store.dart';

/// Root Material 3 widget for the Smart Sewage Driver Android APK.
class DriverApp extends StatelessWidget {
  const DriverApp({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sewage Vehicle Driver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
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
