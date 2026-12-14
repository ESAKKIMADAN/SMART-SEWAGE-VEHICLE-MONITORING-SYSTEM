import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:panchayat_admin/app.dart' as admin_app;
import 'package:panchayat_admin/core/theme/app_theme.dart' as admin_theme;
import 'package:super_admin/core/theme.dart' as sa_theme;
import 'package:super_admin/widgets/shell.dart' as sa_shell;

import 'pages/unified_gate_login_page.dart';
import 'services/web_gate_controller.dart';

/// Unified Web Application hosting the shared Login Gate plus both the
/// Panchayat Admin Portal and the District Super Admin Portal on one host.
class WebGateApp extends StatefulWidget {
  const WebGateApp({super.key, this.controller});

  final WebGateController? controller;

  @override
  State<WebGateApp> createState() => _WebGateAppState();
}

class _WebGateAppState extends State<WebGateApp> {
  late final WebGateController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? WebGateController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final role = _controller.activeRole;

        if (role == GatePortalRole.superAdmin &&
            _controller.superAdminStore != null) {
          return mui.MaterialApp(
            key: const ValueKey('gate-super-admin'),
            title: 'SSVMS — Super Admin Portal',
            debugShowCheckedModeBanner: false,
            theme: sa_theme.AppTheme.light(),
            home: sa_shell.AppShell(
              store: _controller.superAdminStore!,
              onSignOut: _controller.signOut,
            ),
          );
        }

        if (role == GatePortalRole.panchayatAdmin &&
            _controller.adminStore != null) {
          return MaterialApp(
            key: const ValueKey('gate-panchayat-admin'),
            title: 'SSVMS — Panchayat Admin Portal',
            debugShowCheckedModeBanner: false,
            theme: admin_theme.AppTheme.lightTheme(),
            home: admin_app.PanchayatAdminShell(
              store: _controller.adminStore!,
              onLoggedOut: _controller.signOut,
            ),
          );
        }

        return MaterialApp(
          key: const ValueKey('gate-login'),
          title: 'SSVMS — Unified Web Command Gate',
          debugShowCheckedModeBanner: false,
          theme: admin_theme.AppTheme.lightTheme(),
          home: UnifiedGateLoginPage(controller: _controller),
        );
      },
    );
  }
}
