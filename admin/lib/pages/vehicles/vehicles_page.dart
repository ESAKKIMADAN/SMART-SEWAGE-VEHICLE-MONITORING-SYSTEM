import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Vehicle Management module: Add, Edit, View Details, Delete, Search, Filter, History.
class VehiclesPage extends StatefulWidget {
  const VehiclesPage({super.key, required this.store, this.initialQuery = ''});

  final PanchayatAdminStore store;
  final String initialQuery;

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  late TextEditingController _searchController;
  VehicleStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.vehicles.where((v) {
      final matchesQuery = query.isEmpty ||
          v.registrationNumber.toLowerCase().contains(query) ||
          v.ownerName.toLowerCase().contains(query) ||
          (v.assignedDriverName?.toLowerCase().contains(query) ?? false);
      final matchesStatus = _statusFilter == null || v.status == _statusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildToolbar(context, filtered.length),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No vehicles match your filter',
          emptyIcon: Icons.local_shipping_outlined,
          columns: const [
            DataColumn(label: Text('Reg. Number')),
            DataColumn(label: Text('Type & Capacity')),
            DataColumn(label: Text('Owner')),
            DataColumn(label: Text('Assigned Driver')),
            DataColumn(label: Text('Insurance / FC')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((v) {
            return DataRow(cells: [
              DataCell(Text(v.registrationNumber,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
              DataCell(Text('${v.vehicleType}\n${v.capacityLitres} L')),
              DataCell(Text(v.ownerName)),
              DataCell(Text(v.assignedDriverName ?? 'Unassigned')),
              DataCell(Text(
                'Ins: ${AppFormatters.formatDate(v.insuranceExpiry)}\nFC: ${AppFormatters.formatDate(v.fitnessExpiry)}',
                style: const TextStyle(fontSize: 12),
              )),
              DataCell(StatusBadge(
                label: v.status.label,
                tone: AppFormatters.vehicleStatusTone(v.status),
              )),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'View Details & History',
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    onPressed: () => _showVehicleDetails(context, v),
                  ),
                  IconButton(
                    tooltip: 'Edit Vehicle',
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _openVehicleForm(context, existing: v),
                  ),
                  IconButton(
                    tooltip: 'Delete Vehicle',
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: AppTheme.criticalRed),
                    onPressed: () => _confirmDelete(context, v),
                  ),
                ],
              )),
            ]);
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildToolbar(BuildContext context, int count) {
    return Container(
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
                    hintText: 'Search by Reg. No., owner, driver...',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<VehicleStatus?>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(labelText: 'Filter Status'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Statuses')),
                    ...VehicleStatus.values.map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    ),
                  ],
                  onChanged: (val) => setState(() => _statusFilter = val),
                ),
              ),
              Text(
                '$count vehicles',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () => _openVehicleForm(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Vehicle'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, VehicleModel v) async {
    final ok = await CommonDialog.confirm(
      context,
      title: 'Delete Vehicle',
      message:
          'Are you sure you want to remove ${v.registrationNumber} from the Panchayat registry?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (ok && context.mounted) {
      widget.store.deleteVehicle(v.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${v.registrationNumber}')),
      );
    }
  }

  void _showVehicleDetails(BuildContext context, VehicleModel v) {
    final history = widget.store.tripsForVehicle(v.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Vehicle Details — ${v.registrationNumber}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('Type', v.vehicleType),
                _detailRow('Capacity', '${v.capacityLitres} Litres'),
                _detailRow('Owner', v.ownerName),
                _detailRow(
                    'Assigned Driver', v.assignedDriverName ?? 'Unassigned'),
                _detailRow('Insurance Expiry',
                    AppFormatters.formatDate(v.insuranceExpiry)),
                _detailRow('Fitness Cert Expiry',
                    AppFormatters.formatDate(v.fitnessExpiry)),
                _detailRow('Status', v.status.label),
                const Divider(height: 24),
                Text(
                  widget.store.isRemote
                      ? 'Assignment & Trip History'
                      : 'Assignment & Trip History (Sample)',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (history.isEmpty)
                  const Text(
                      'No trip history recorded for this vehicle yet — assign a trip under Trip Assignment.',
                      style: TextStyle(color: AppTheme.textSecondary))
                else
                  ...history.take(5).map(
                        (t) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${t.tripCode} • ${t.collectionLocation}'),
                          subtitle: Text(
                              'Driver: ${t.driverName} → ${t.disposalLocationName}'),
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

  Widget _detailRow(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 150,
              child: Text(k,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary)),
            ),
            Expanded(child: Text(v)),
          ],
        ),
      );

  Future<void> _openVehicleForm(BuildContext context,
      {VehicleModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final regCtrl =
        TextEditingController(text: existing?.registrationNumber ?? '');
    final typeCtrl = TextEditingController(
        text: existing?.vehicleType ?? 'Vacuum Suction Tanker');
    final capCtrl = TextEditingController(
        text: (existing?.capacityLitres ?? 5000).toString());

    var selectedOwner = widget.store.owners.firstWhere(
      (o) => o.id == existing?.ownerId,
      orElse: () => widget.store.owners.first,
    );
    var selectedDriverId = existing?.assignedDriverId;
    var selectedStatus = existing?.status ?? VehicleStatus.available;
    var insuranceExpiry =
        existing?.insuranceExpiry ?? DateTime.now().add(const Duration(days: 180));
    var fitnessExpiry =
        existing?.fitnessExpiry ?? DateTime.now().add(const Duration(days: 180));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Vehicle' : 'Edit Vehicle'),
          content: SizedBox(
            width: 500,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: regCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Vehicle Registration Number *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Registration number is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: typeCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Vehicle Type *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vehicle type is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: capCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Vehicle Capacity (Litres) *'),
                      validator: (v) {
                        final parsed = int.tryParse(v ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid capacity in litres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedOwner.id,
                      decoration: const InputDecoration(labelText: 'Owner *'),
                      items: widget.store.owners
                          .map((o) =>
                              DropdownMenuItem(value: o.id, child: Text(o.name)))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        setDialogState(() {
                          selectedOwner = widget.store.owners
                              .firstWhere((o) => o.id == id);
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: selectedDriverId,
                      decoration:
                          const InputDecoration(labelText: 'Assigned Driver'),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('Unassigned')),
                        ...widget.store.drivers.map((d) => DropdownMenuItem(
                            value: d.id, child: Text(d.name))),
                      ],
                      onChanged: (id) =>
                          setDialogState(() => selectedDriverId = id),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<VehicleStatus>(
                      initialValue: selectedStatus,
                      decoration:
                          const InputDecoration(labelText: 'Vehicle Status *'),
                      items: VehicleStatus.values
                          .map((s) =>
                              DropdownMenuItem(value: s, child: Text(s.label)))
                          .toList(),
                      onChanged: (s) {
                        if (s != null) setDialogState(() => selectedStatus = s);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: insuranceExpiry,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setDialogState(() => insuranceExpiry = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                                'Ins: ${AppFormatters.formatDate(insuranceExpiry)}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: fitnessExpiry,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setDialogState(() => fitnessExpiry = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                                'FC: ${AppFormatters.formatDate(fitnessExpiry)}'),
                          ),
                        ),
                      ],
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
                final driver = selectedDriverId == null
                    ? null
                    : widget.store.drivers
                        .firstWhere((d) => d.id == selectedDriverId);
                final model = VehicleModel(
                  id: existing?.id ??
                      'veh-${DateTime.now().millisecondsSinceEpoch}',
                  panchayatId: widget.store.panchayatId,
                  registrationNumber: regCtrl.text.trim().toUpperCase(),
                  vehicleType: typeCtrl.text.trim(),
                  capacityLitres: int.parse(capCtrl.text.trim()),
                  ownerId: selectedOwner.id,
                  ownerName: selectedOwner.name,
                  assignedDriverId: driver?.id,
                  assignedDriverName: driver?.name,
                  insuranceExpiry: insuranceExpiry,
                  fitnessExpiry: fitnessExpiry,
                  status: selectedStatus,
                  lastKnownLat: existing?.lastKnownLat ?? 12.7900,
                  lastKnownLng: existing?.lastKnownLng ?? 80.0200,
                  lastLocationUpdate: DateTime.now(),
                );
                if (existing == null) {
                  widget.store.addVehicle(model);
                } else {
                  widget.store.updateVehicle(model);
                }
                Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Add Vehicle' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}
