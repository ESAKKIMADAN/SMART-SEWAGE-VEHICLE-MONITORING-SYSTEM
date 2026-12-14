import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/driver_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Driver Management module (no passwords or auth secrets exposed).
class DriversPage extends StatefulWidget {
  const DriversPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<DriversPage> createState() => _DriversPageState();
}

class _DriversPageState extends State<DriversPage> {
  final _searchController = TextEditingController();
  DriverEmploymentStatus? _statusFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.drivers.where((d) {
      final matchesQuery =
          query.isEmpty ||
          d.name.toLowerCase().contains(query) ||
          d.mobileNumber.toLowerCase().contains(query) ||
          d.licenceNumber.toLowerCase().contains(query) ||
          (d.assignedVehicleNumber?.toLowerCase().contains(query) ?? false);
      final matchesStatus =
          _statusFilter == null || d.employmentStatus == _statusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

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
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Search driver, licence, vehicle...',
                        prefixIcon: Icon(Icons.search, size: 18),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: PopupMenuButton<DriverEmploymentStatus?>(
                      tooltip: 'Filter drivers by employment status',
                      onSelected: (status) =>
                          setState(() => _statusFilter = status),
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: null, child: Text('All')),
                    child: DropdownButtonFormField<DriverEmploymentStatus?>(
                      initialValue: _statusFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('All Statuses')),
                        ...DriverEmploymentStatus.values.map(
                          (status) => PopupMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                        ),
                      ],
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.borderSubtle),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.filter_list, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Status: ${_statusFilter?.label ?? 'All'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _openDriverForm(context),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add Driver'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No drivers match your filter',
          emptyIcon: Icons.badge_outlined,
          columns: const [
            DataColumn(label: Text('Driver Name')),
            DataColumn(label: Text('Mobile / Email')),
            DataColumn(label: Text('Licence & Expiry')),
            DataColumn(label: Text('Assigned Vehicle')),
            DataColumn(label: Text('Employment Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((d) {
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    d.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(
                  Text(
                    '${d.mobileNumber}\n${d.email}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                DataCell(
                  Text(
                    '${d.licenceNumber}\nExp: ${AppFormatters.formatDate(d.licenceExpiry)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                DataCell(Text(d.assignedVehicleNumber ?? 'Unassigned')),
                DataCell(
                  StatusBadge(
                    label: d.employmentStatus.label,
                    tone: AppFormatters.driverStatusTone(d.employmentStatus),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'View Details & Trip History',
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        onPressed: () => _showDriverDetails(context, d),
                      ),
                      IconButton(
                        tooltip: 'Assign Vehicle',
                        icon: const Icon(
                          Icons.local_shipping_outlined,
                          size: 18,
                        ),
                        onPressed: () => _openAssignVehicleDialog(context, d),
                      ),
                      IconButton(
                        tooltip: 'Edit Driver',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openDriverForm(context, existing: d),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  void _showDriverDetails(BuildContext context, DriverModel d) {
    final trips = widget.store.tripsForDriver(d.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          d.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mobile: ${d.mobileNumber}'),
                Text('Email: ${d.email}'),
                Text('Licence Number: ${d.licenceNumber}'),
                Text(
                  'Licence Expiry: ${AppFormatters.formatDate(d.licenceExpiry)}',
                ),
                Text(
                  'Assigned Vehicle: ${d.assignedVehicleNumber ?? 'Unassigned'}',
                ),
                Text('Employment Status: ${d.employmentStatus.label}'),
                const Divider(height: 24),
                Text(
                  'Trip History (${trips.length})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (trips.isEmpty)
                  const Text('No trips recorded for this driver.')
                else
                  ...trips
                      .take(5)
                      .map(
                        (t) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${t.tripCode} • ${t.vehicleNumber}'),
                          subtitle: Text(
                            '${t.collectionLocation} → ${t.disposalLocationName}',
                          ),
                          trailing: StatusBadge(
                            label: t.status.label,
                            tone: AppFormatters.tripStatusTone(t.status),
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAssignVehicleDialog(
    BuildContext context,
    DriverModel d,
  ) async {
    String? selectedVehicleId = d.assignedVehicleId;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Assign Vehicle to ${d.name}'),
          content: SizedBox(
            width: 420,
            child: DropdownButtonFormField<String?>(
              initialValue: selectedVehicleId,
              decoration: const InputDecoration(labelText: 'Select Vehicle'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Unassigned')),
                ...widget.store.vehicles.map(
                  (v) => DropdownMenuItem(
                    value: v.id,
                    child: Text('${v.registrationNumber} (${v.status.label})'),
                  ),
                ),
              ],
              onChanged: (val) => setDialogState(() => selectedVehicleId = val),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.store.assignVehicleToDriver(
                  driverId: d.id,
                  vehicleId: selectedVehicleId,
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save Assignment'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDriverForm(
    BuildContext context, {
    DriverModel? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.mobileNumber ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final licenceCtrl = TextEditingController(
      text: existing?.licenceNumber ?? '',
    );
    final licenceCtrl =
        TextEditingController(text: existing?.licenceNumber ?? '');
    final pinCtrl = TextEditingController(text: existing?.loginPin ?? '');
    var licenceExpiry =
        existing?.licenceExpiry ??
        DateTime.now().add(const Duration(days: 365));
    var selectedVehicleId = existing?.assignedVehicleId;
    var empStatus = existing?.employmentStatus ?? DriverEmploymentStatus.active;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Driver' : 'Edit Driver'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Driver Name *',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Driver name is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                      ),
                      validator: (v) => (v == null || v.trim().length < 10)
                          ? 'Valid mobile number required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'Email *'),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Valid email required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: licenceCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Licence Number *',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Licence number is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: pinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: existing == null
                            ? 'Driver APK Login PIN (default 1234)'
                            : 'Driver APK Login PIN (leave blank to keep)',
                        hintText: '1234',
                      ),
                      validator: (v) {
                        final trimmed = (v ?? '').trim();
                        if (trimmed.isNotEmpty && trimmed.length < 4) {
                          return 'PIN must be at least 4 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: licenceExpiry,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2038),
                        );
                        if (picked != null) {
                          setDialogState(() => licenceExpiry = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(
                        'Licence Expiry: ${AppFormatters.formatDate(licenceExpiry)}',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: selectedVehicleId,
                      decoration: const InputDecoration(
                        labelText: 'Assigned Vehicle',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        ...widget.store.vehicles.map(
                          (v) => DropdownMenuItem(
                            value: v.id,
                            child: Text(v.registrationNumber),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => selectedVehicleId = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<DriverEmploymentStatus>(
                      initialValue: empStatus,
                      decoration: const InputDecoration(
                        labelText: 'Employment Status *',
                      ),
                      items: DriverEmploymentStatus.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                      onChanged: (s) {
                        if (s != null) setDialogState(() => empStatus = s);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final veh = selectedVehicleId == null
                    ? null
                    : widget.store.vehicles.firstWhere(
                        (v) => v.id == selectedVehicleId,
                      );
                    : widget.store.vehicles
                        .firstWhere((v) => v.id == selectedVehicleId);
                final pinText = pinCtrl.text.trim();
                final resolvedPin = pinText.isNotEmpty
                    ? pinText
                    : (existing == null ? '1234' : existing.loginPin);
                final model = DriverModel(
                  id:
                      existing?.id ??
                      'drv-${DateTime.now().millisecondsSinceEpoch}',
                  authUserId: existing?.authUserId,
                  panchayatId: widget.store.panchayatId,
                  name: nameCtrl.text.trim(),
                  mobileNumber: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  licenceNumber: licenceCtrl.text.trim().toUpperCase(),
                  licenceExpiry: licenceExpiry,
                  loginPin: resolvedPin,
                  assignedVehicleId: veh?.id,
                  assignedVehicleNumber: veh?.registrationNumber,
                  employmentStatus: empStatus,
                );
                if (existing == null) {
                  widget.store.addDriver(model);
                } else {
                  widget.store.updateDriver(model);
                }
                Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Add Driver' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}
