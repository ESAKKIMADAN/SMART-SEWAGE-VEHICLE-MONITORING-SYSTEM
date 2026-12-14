import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/routing/app_routes.dart';
import '../core/theme/app_theme.dart';

/// Clean white + very light green navigation sidebar matched to the Vehicle App.
class AdminSidebar extends StatelessWidget {
  const AdminSidebar({
    super.key,
    required this.selectedRoute,
    required this.onSelectRoute,
    required this.activeAlertCount,
    this.isDrawer = false,
  });

  final AppRoute selectedRoute;
  final ValueChanged<AppRoute> onSelectRoute;
  final int activeAlertCount;
  final bool isDrawer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConstants.sidebarWidth,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: AppTheme.borderSubtle),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: AppTheme.borderSubtle),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppTheme.lightGreenCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.lightGreenBorder),
                    ),
                    child: Image.asset(
                      'assets/images/tn_logo.png',
                      package: 'panchayat_admin',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.water_drop_outlined,
                        color: AppTheme.logoGreen,
                        size: 22,
                      ),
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
                            color: AppTheme.blackText,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Panchayat Admin',
                          style: TextStyle(
                            color: AppTheme.logoGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                itemCount: AppRoute.values.length,
                itemBuilder: (context, index) {
                  final route = AppRoute.values[index];
                  final isSelected = route == selectedRoute;
                  final badgeCount =
                      route == AppRoute.alerts ? activeAlertCount : 0;
                  final badgeCount = switch (route) {
                    AppRoute.alerts => activeAlertCount,
                    AppRoute.tripHistory => pendingVerificationCount,
                    _ => 0,
                  };

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: isSelected
                          ? AppTheme.lightGreenCard
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: isSelected
                            ? const BorderSide(color: AppTheme.lightGreenBorder)
                            : BorderSide.none,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () {
                          onSelectRoute(route);
                          if (isDrawer) Navigator.of(context).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected ? route.selectedIcon : route.icon,
                                size: 19,
                                color: isSelected
                                    ? AppTheme.logoGreen
                                    : AppTheme.subtleLabel,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  route.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppTheme.blackText
                                        : AppTheme.subtleLabel,
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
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
                  top: BorderSide(color: AppTheme.borderSubtle),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: AppTheme.logoGreen,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'TN Govt Portal Theme',
                      style: TextStyle(
                        color: AppTheme.subtleLabel,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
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
