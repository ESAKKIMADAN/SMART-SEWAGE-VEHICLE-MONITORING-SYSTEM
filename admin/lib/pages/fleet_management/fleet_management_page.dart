import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/panchayat_admin_store.dart';
import '../owners_drivers/drivers_page.dart';
import '../vehicles/vehicles_page.dart';

enum FleetManagementSection { vehicles, drivers }

class FleetManagementPage extends StatefulWidget {
  const FleetManagementPage({
    super.key,
    required this.store,
    this.initialQuery = '',
    this.initialSection = FleetManagementSection.vehicles,
  });

  final PanchayatAdminStore store;
  final String initialQuery;
  final FleetManagementSection initialSection;

  @override
  State<FleetManagementPage> createState() => _FleetManagementPageState();
}

class _FleetManagementPageState extends State<FleetManagementPage> {
  late FleetManagementSection _section;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.contentSectionBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Manage your vehicles and drivers in one place.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<FleetManagementSection>(
                segments: const [
                  ButtonSegment(
                    value: FleetManagementSection.vehicles,
                    icon: Icon(Icons.local_shipping_outlined),
                    label: Text('Vehicles'),
                  ),
                  ButtonSegment(
                    value: FleetManagementSection.drivers,
                    icon: Icon(Icons.badge_outlined),
                    label: Text('Drivers'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (selection) {
                  setState(() => _section = selection.first);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_section == FleetManagementSection.vehicles)
          VehiclesPage(
            key: const ValueKey(FleetManagementSection.vehicles),
            store: widget.store,
            initialQuery: widget.initialQuery,
          )
        else
          DriversPage(
            key: const ValueKey(FleetManagementSection.drivers),
            store: widget.store,
          ),
      ],
    );
  }
}
