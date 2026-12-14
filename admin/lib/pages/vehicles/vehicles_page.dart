import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/vehicle_model.dart';
import '../../models/owner_model.dart';
import '../../models/driver_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Vehicle registry and vehicle login administration.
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
      final matchesQuery =
          query.isEmpty ||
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
            DataColumn(label: Text('Owner / Driver')),
            DataColumn(label: Text('Contact')),
            DataColumn(label: Text('Parking Location')),
            DataColumn(label: Text('Vehicle Login')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((v) {
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    v.registrationNumber,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    '${v.ownerName}\n${v.driverName.isEmpty ? v.assignedDriverName ?? 'Driver not set' : v.driverName}',
                  ),
                ),
                DataCell(
                  Text(
                    'Owner: ${v.ownerPhone}\nDriver: ${v.driverPhone}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                DataCell(Text(v.parkingLocation)),
                DataCell(
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.registrationNumber,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        !v.loginEnabled
                            ? 'Deactivated'
                            : v.passwordResetRequired
                            ? 'Password setup required'
                            : 'Enabled',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                DataCell(
                  StatusBadge(
                    label: v.status.label,
                    tone: AppFormatters.vehicleStatusTone(v.status),
                  ),
                ),
                DataCell(
                  Row(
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
                        tooltip: 'Reset vehicle password',
                        icon: const Icon(Icons.key_outlined, size: 18),
                        onPressed: () =>
                            _confirmLoginChange(context, v, reset: true),
                      ),
                      IconButton(
                        tooltip: v.loginEnabled
                            ? 'Deactivate vehicle login'
                            : 'Activate vehicle login',
                        icon: Icon(
                          v.loginEnabled
                              ? Icons.person_off_outlined
                              : Icons.person_add_alt_1_outlined,
                          size: 18,
                        ),
                        onPressed: () =>
                            _confirmLoginChange(context, v, reset: false),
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

  Future<void> _confirmLoginChange(
    BuildContext context,
    VehicleModel vehicle, {
    required bool reset,
  }) async {
    final enabling = !vehicle.loginEnabled && !reset;
    final ok = await CommonDialog.confirm(
      context,
      title: reset
          ? 'Request Password Reset'
          : enabling
          ? 'Activate Vehicle Login'
          : 'Deactivate Vehicle Login',
      message: reset
          ? 'Mark the login for ${vehicle.registrationNumber} as requiring a password reset? No password will be displayed or stored.'
          : '${enabling ? 'Allow' : 'Block'} sign-in for ${vehicle.registrationNumber}?',
      confirmLabel: reset
          ? 'Request Reset'
          : enabling
          ? 'Activate'
          : 'Deactivate',
    );
    if (!ok || !context.mounted) return;
    if (reset) {
      widget.store.requestVehiclePasswordReset(vehicle.id);
    } else {
      widget.store.setVehicleLoginEnabled(vehicle.id, enabling);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          reset
              ? 'Password reset marked. Connect an authentication service to issue it securely.'
              : 'Vehicle login ${enabling ? 'activated' : 'deactivated'}.',
        ),
      ),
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
                child: PopupMenuButton<VehicleStatus?>(
                  tooltip: 'Filter vehicles by status',
                  onSelected: (status) =>
                      setState(() => _statusFilter = status),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: null, child: Text('All')),
                    ...VehicleStatus.values.map(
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
              Text(
                '$count vehicles',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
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

  void _showVehicleDetails(BuildContext context, VehicleModel v) {
    final history = widget.store.tripsForVehicle(v.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Vehicle Details — ${v.registrationNumber}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('Type', v.vehicleType),
                _detailRow('Capacity', '${v.capacityLitres} Litres'),
                _detailRow('Owner', v.ownerName),
                _detailRow('Owner Phone', v.ownerPhone),
                _detailRow(
                  'Owner Email',
                  v.ownerEmail.isEmpty ? '—' : v.ownerEmail,
                ),
                _detailRow('Owner Address', v.ownerAddress),
                _detailRow('Driver', v.driverName.isEmpty ? '—' : v.driverName),
                _detailRow('Driver Phone', v.driverPhone),
                _detailRow('Parking Location', v.parkingLocation),
                _detailRow('Vehicle Login ID', v.registrationNumber),
                _detailRow(
                  'Login Status',
                  !v.loginEnabled
                      ? 'Deactivated'
                      : v.passwordResetRequired
                      ? 'Password setup required'
                      : 'Enabled',
                ),
                _detailRow(
                  'Insurance Expiry',
                  AppFormatters.formatDate(v.insuranceExpiry),
                ),
                _detailRow(
                  'Fitness Cert Expiry',
                  AppFormatters.formatDate(v.fitnessExpiry),
                ),
                _detailRow('Status', v.status.label),
                const Divider(height: 24),
                const Text(
                  'Assignment & Trip History (Sample)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (history.isEmpty)
                  const Text(
                    'No trip history recorded for this vehicle.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  )
                else
                  ...history
                      .take(5)
                      .map(
                        (t) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${t.tripCode} • ${t.collectionLocation}',
                          ),
                          subtitle: Text(
                            'Driver: ${t.driverName} → ${t.disposalLocationName}',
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

  Widget _detailRow(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: 150,
          child: Text(
            k,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Expanded(child: Text(v)),
      ],
    ),
  );

  Future<void> _openVehicleForm(
    BuildContext context, {
    VehicleModel? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final regCtrl = TextEditingController(
      text: existing?.registrationNumber ?? '',
    );
    final typeCtrl = TextEditingController(
      text: existing?.vehicleType ?? 'Vacuum Suction Tanker',
    );
    final capCtrl = TextEditingController(
      text: (existing?.capacityLitres ?? 5000).toString(),
    );
    final ownerNameCtrl = TextEditingController(
      text: existing?.ownerName ?? '',
    );
    final ownerPhoneCtrl = TextEditingController(
      text: existing?.ownerPhone.replaceAll(RegExp(r'\D'), '') ?? '',
    );
    final ownerEmailCtrl = TextEditingController(
      text: existing?.ownerEmail ?? '',
    );
    final ownerAddressCtrl = TextEditingController(
      text: existing?.ownerAddress ?? '',
    );
    final driverNameCtrl = TextEditingController(
      text: existing?.driverName.isNotEmpty == true
          ? existing!.driverName
          : existing?.assignedDriverName ?? '',
    );
    final driverPhoneCtrl = TextEditingController(
      text: existing?.driverPhone.replaceAll(RegExp(r'\D'), '') ?? '',
    );
    final parkingCtrl = TextEditingController(
      text: existing?.parkingLocation ?? '',
    );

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
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Number / Login ID *',
                      ),
                      validator: (v) {
                        final value = (v ?? '').trim().toUpperCase();
                        if (value.isEmpty) return 'Vehicle number is required';
                        if (!RegExp(r'^[A-Z0-9-]+$').hasMatch(value)) {
                          return 'Use capital letters, numbers or hyphens; no spaces';
                        }
                        if (widget.store.vehicleNumberExists(
                          value,
                          exceptId: existing?.id,
                        )) {
                          return 'This vehicle number is already registered';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: typeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Type *',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vehicle type is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: capCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Capacity (Litres) *',
                      ),
                      validator: (v) {
                        final parsed = int.tryParse(v ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid capacity in litres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Owner details',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: ownerNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Owner Name *',
                      ),
                      validator: _requiredValidator('Owner name'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: ownerPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Owner Phone (10 digits) *',
                      ),
                      validator: _phoneValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: ownerEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Owner Email (optional)',
                      ),
                      validator: (value) {
                        final email = (value ?? '').trim();
                        if (email.isNotEmpty &&
                            !RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(email)) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: ownerAddressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Owner Address *',
                      ),
                      validator: _requiredValidator('Owner address'),
                    ),
                    const Divider(height: 28),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Driver details',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: driverNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Driver Name *',
                      ),
                      validator: _requiredValidator('Driver name'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: driverPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Driver Phone (10 digits) *',
                      ),
                      validator: _phoneValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: parkingCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Parking Location *',
                      ),
                      validator: _requiredValidator('Parking location'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'A login ID will be the vehicle number. Password issuance and first-login password change require the connected authentication service; no password is stored or displayed in this demo.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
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
                final vehicleId =
                    existing?.id ??
                    'veh-${DateTime.now().microsecondsSinceEpoch}';
                final ownerId =
                    existing?.ownerId ??
                    'own-${DateTime.now().microsecondsSinceEpoch}';
                final matchingOwners = widget.store.owners
                    .where((owner) => owner.id == ownerId)
                    .toList();
                final owner = OwnerModel(
                  id: ownerId,
                  panchayatId: widget.store.panchayatId,
                  name: ownerNameCtrl.text.trim(),
                  mobileNumber: ownerPhoneCtrl.text.trim(),
                  email: ownerEmailCtrl.text.trim(),
                  address: ownerAddressCtrl.text.trim(),
                  registrationDetails: matchingOwners.isEmpty
                      ? 'Not provided'
                      : matchingOwners.first.registrationDetails,
                  isActive: true,
                );
                if (existing == null) {
                  widget.store.addOwner(owner);
                } else {
                  widget.store.updateOwner(owner);
                }

                final matchingDrivers = widget.store.drivers
                    .where((driver) => driver.id == existing?.assignedDriverId)
                    .toList();
                final existingDriver = matchingDrivers.isEmpty
                    ? null
                    : matchingDrivers.first;
                final driverId =
                    existingDriver?.id ??
                    'drv-${DateTime.now().microsecondsSinceEpoch}';
                final driver = DriverModel(
                  id: driverId,
                  panchayatId: widget.store.panchayatId,
                  name: driverNameCtrl.text.trim(),
                  mobileNumber: driverPhoneCtrl.text.trim(),
                  email: existingDriver?.email ?? '',
                final regUpper = regCtrl.text.trim().toUpperCase();
                final regSlug = regUpper
                    .toLowerCase()
                    .replaceAll(RegExp(r'[^a-z0-9]'), '');
                final fallbackEmail =
                    '${regSlug.isEmpty ? driverId : regSlug}@driver.ssvms.local';
                final driver = DriverModel(
                  id: driverId,
                  authUserId: existingDriver?.authUserId,
                  panchayatId: widget.store.panchayatId,
                  name: driverNameCtrl.text.trim(),
                  mobileNumber: driverPhoneCtrl.text.trim(),
                  email: (existingDriver?.email.trim().isNotEmpty ?? false)
                      ? existingDriver!.email
                      : fallbackEmail,
                  licenceNumber:
                      existingDriver?.licenceNumber ?? 'NOT-PROVIDED',
                  licenceExpiry:
                      existingDriver?.licenceExpiry ??
                      DateTime.now().add(const Duration(days: 365)),
                  assignedVehicleId: vehicleId,
                  assignedVehicleNumber: regCtrl.text.trim().toUpperCase(),
                  loginPin: existingDriver?.loginPin ?? '1234',
                  assignedVehicleId: vehicleId,
                  assignedVehicleNumber: regUpper,
                  employmentStatus:
                      existingDriver?.employmentStatus ??
                      DriverEmploymentStatus.active,
                );
                if (existingDriver == null) {
                  widget.store.addDriver(driver);
                } else {
                  widget.store.updateDriver(driver);
                }
                final model = VehicleModel(
                  id: vehicleId,
                  panchayatId: widget.store.panchayatId,
                  registrationNumber: regCtrl.text.trim().toUpperCase(),
                  vehicleType: typeCtrl.text.trim(),
                  capacityLitres: int.parse(capCtrl.text.trim()),
                  ownerId: owner.id,
                  ownerName: owner.name,
                  ownerPhone: owner.mobileNumber,
                  ownerEmail: owner.email,
                  ownerAddress: owner.address,
                  driverName: driver.name,
                  driverPhone: driver.mobileNumber,
                  parkingLocation: parkingCtrl.text.trim(),
                  assignedDriverId: driver.id,
                  assignedDriverName: driver.name,
                  insuranceExpiry:
                      existing?.insuranceExpiry ??
                      DateTime.now().add(const Duration(days: 180)),
                  fitnessExpiry:
                      existing?.fitnessExpiry ??
                      DateTime.now().add(const Duration(days: 180)),
                  status: existing?.status ?? VehicleStatus.available,
                  lastKnownLat: existing?.lastKnownLat ?? 12.7900,
                  lastKnownLng: existing?.lastKnownLng ?? 80.0200,
                  lastLocationUpdate: DateTime.now(),
                  loginEnabled: existing?.loginEnabled ?? true,
                  passwordResetRequired:
                      existing?.passwordResetRequired ?? true,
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

  String? Function(String?) _requiredValidator(String label) =>
      (value) =>
          value == null || value.trim().isEmpty ? '$label is required' : null;

  String? _phoneValidator(String? value) =>
      RegExp(r'^\d{10}$').hasMatch((value ?? '').trim())
      ? null
      : 'Enter a 10-digit mobile number';
}
