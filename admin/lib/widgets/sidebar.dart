import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/routing/app_routes.dart';
import '../core/theme/app_theme.dart';

/// Dark navy blue navigation sidebar (reused in Drawer on smaller screens).
class AdminSidebar extends StatelessWidget {
  const AdminSidebar({
    super.key,
    required this.selectedRoute,
    required this.onSelectRoute,
    required this.activeAlertCount,
    required this.pendingVerificationCount,
    this.isDrawer = false,
  });

  final AppRoute selectedRoute;
  final ValueChanged<AppRoute> onSelectRoute;
  final int activeAlertCount;
  final int pendingVerificationCount;
  final bool isDrawer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConstants.sidebarWidth,
      color: AppTheme.navySidebar,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              decoration: const BoxDecoration(
                color: AppTheme.navySidebarDark,
                border: Border(
                  bottom: BorderSide(color: Color(0xFF1E3A5F)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.water_drop_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appShortName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Panchayat Admin',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                itemCount: AppRoute.values.length,
                itemBuilder: (context, index) {
                  final route = AppRoute.values[index];
                  final isSelected = route == selectedRoute;
                  final badgeCount = switch (route) {
                    AppRoute.alerts => activeAlertCount,
                    AppRoute.disposalVerification => pendingVerificationCount,
                    _ => 0,
                  };

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: isSelected
                          ? AppTheme.navySidebarHighlight
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          onSelectRoute(route);
                          if (isDrawer) Navigator.of(context).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected ? route.selectedIcon : route.icon,
                                size: 19,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFFCBD5E1),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  route.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFFCBD5E1),
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (badgeCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: route == AppRoute.alerts
                                        ? AppTheme.criticalRed
                                        : AppTheme.warningOrange,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$badgeCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0xFF1E3A5F)),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined,
                      size: 16, color: Color(0xFF94A3B8)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo Mode • Local Data',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
