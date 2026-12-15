import 'package:flutter/material.dart';

import 'core/fstp_config.dart';
import 'core/theme/fstp_theme.dart';
import 'pages/auth/fstp_login_page.dart';
import 'pages/home/home_shell.dart';
import 'services/fstp_store.dart';
import 'widgets/fstp_widgets.dart';

class FstpApp extends StatelessWidget {
  const FstpApp({super.key, required this.store});

  final FstpStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: FstpConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: FstpTheme.light(),
      // On a laptop the app is shown inside a phone frame (demo / PWA).
      builder: (context, child) => PhoneFrame(child: child ?? const SizedBox()),
      home: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.ready) return const FstpSplash();
          if (!store.isSignedIn) return FstpLoginPage(store: store);
          return HomeShell(store: store);
        },
      ),
    );
  }
}
