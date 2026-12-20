import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/owner_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Owner directory shown as the Owners tab within Fleet & Driver Management.
class OwnersPage extends StatefulWidget {
  const OwnersPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<OwnersPage> createState() => _OwnersPageState();
}

class _OwnersPageState extends State<OwnersPage> {
  final _searchController = TextEditingController();
  bool? _activeFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.owners.where((o) {
      final matchesQuery =
          query.isEmpty ||
          o.name.toLowerCase().contains(query) ||
          o.mobileNumber.toLowerCase().contains(query) ||
          o.email.toLowerCase().contains(query) ||
          o.contactPerson.toLowerCase().contains(query) ||
          o.registrationDetails.toLowerCase().contains(query);
      final matchesActive =
          _activeFilter == null || o.isActive == _activeFilter;
      return matchesQuery && matchesActive;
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
                        hintText: 'Search owner, phone, reg. no...',
                        prefixIcon: Icon(Icons.search, size: 18),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<bool?>(
                      initialValue: _activeFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Filter'),
                      items: const [
                        DropdownMenuItem(
                          value: null,
                          child: Text('All Owners'),
                        ),
                        DropdownMenuItem(
                          value: true,
                          child: Text('Active Only'),
                        ),
                        DropdownMenuItem(
                          value: false,
                          child: Text('Inactive Only'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _activeFilter = v),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _openOwnerForm(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Owner'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No owners found',
          emptyIcon: Icons.business_outlined,
          columns: const [
            DataColumn(label: Text('Owner / Company')),
            DataColumn(label: Text('Contact')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Registration')),
            DataColumn(label: Text('Associated Vehicles')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((o) {
            final assoc = widget.store.vehiclesForOwner(o.id);
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    o.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(Text(o.mobileNumber)),
                DataCell(Text(o.email)),
                DataCell(Text(o.registrationDetails)),
                DataCell(
                  Tooltip(
                    message: assoc
                        .map((vehicle) => vehicle.registrationNumber)
                        .join('\n'),
                    child: Text(
                      '${assoc.length} vehicle(s)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                DataCell(
                  StatusBadge(
                    label: o.isActive ? 'Active' : 'Inactive',
                    tone: o.isActive ? BadgeTone.success : BadgeTone.neutral,
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'View Owner & Vehicles',
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        onPressed: () => _showOwnerDetails(context, o),
                      ),
                      IconButton(
                        tooltip: 'Edit Owner',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openOwnerForm(context, existing: o),
                      ),
                      IconButton(
                        tooltip: o.isActive
                            ? 'Deactivate owner'
                            : 'Activate owner',
                        icon: Icon(
                          o.isActive
                              ? Icons.person_off_outlined
                              : Icons.person_add_alt_1_outlined,
                          size: 18,
                        ),
                        onPressed: () =>
                            widget.store.setOwnerActive(o.id, !o.isActive),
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

  void _showOwnerDetails(BuildContext context, OwnerModel o) {
    final assoc = widget.store.vehiclesForOwner(o.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          o.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mobile: ${o.mobileNumber}'),
                Text('Email: ${o.email}'),
                if (o.contactPerson.isNotEmpty)
                  Text('Contact person: ${o.contactPerson}'),
                Text('Address: ${o.address}'),
                Text(
                  'Panchayat: ${o.panchayatName.isEmpty ? widget.store.panchayatName : o.panchayatName}',
                ),
                Text('Registration: ${o.registrationDetails}'),
                const Text(
                  'Registration history: Not available in the current data model.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                Text('Owner status: ${o.isActive ? 'Active' : 'Inactive'}'),
                const Divider(height: 24),
                Text(
                  'Associated Vehicles (${assoc.length})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (assoc.isEmpty)
                  const Text('No vehicles registered under this owner.')
                else ...[
                  Text(
                    'Active: ${assoc.where((vehicle) => vehicle.status != VehicleStatus.inactive).length}  •  Inactive: ${assoc.where((vehicle) => vehicle.status == VehicleStatus.inactive).length}',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  ...assoc.map(
                    (v) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.local_shipping_outlined),
                      title: Text(v.registrationNumber),
                      subtitle: Text(
                        '${v.vehicleType} • ${v.capacityLitres}L • ${v.status.label}',
                      ),
                    ),
                  ),
                ],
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

  Future<void> _openOwnerForm(
    BuildContext context, {
    OwnerModel? existing,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _OwnerFormDialog(store: widget.store, existing: existing),
    );
  }
}

class _OwnerFormDialog extends StatefulWidget {
  const _OwnerFormDialog({required this.store, this.existing});

  final PanchayatAdminStore store;
  final OwnerModel? existing;

  @override
  State<_OwnerFormDialog> createState() => _OwnerFormDialogState();
}

class _OwnerFormDialogState extends State<_OwnerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _registrationController;
  late final TextEditingController _panchayatController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final owner = widget.existing;
    _nameController = TextEditingController(text: owner?.name ?? '');
    _contactController = TextEditingController(
      text: owner?.contactPerson ?? '',
    );
    _phoneController = TextEditingController(text: owner?.mobileNumber ?? '');
    _emailController = TextEditingController(text: owner?.email ?? '');
    _addressController = TextEditingController(text: owner?.address ?? '');
    _registrationController = TextEditingController(
      text: owner?.registrationDetails ?? '',
    );
    _panchayatController = TextEditingController(
      text: owner?.panchayatName ?? widget.store.panchayatName,
    );
    _isActive = owner?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _registrationController.dispose();
    _panchayatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? 'Add Owner' : 'Edit Owner'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Owner / Company Name *',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Owner name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contactController,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number *',
                  ),
                  validator: _validatePhone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address *',
                  ),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Address *'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Address is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _registrationController,
                  decoration: const InputDecoration(
                    labelText: 'Business / Registration Number *',
                  ),
                  validator: (value) {
                    final registration = (value ?? '').trim();
                    if (registration.isEmpty) {
                      return 'Registration number is required';
                    }
                    if (widget.store.ownerRegistrationExists(
                      registration,
                      exceptId: existing?.id,
                    )) {
                      return 'This registration number is already in use';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _panchayatController,
                  decoration: const InputDecoration(labelText: 'Panchayat *'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Panchayat is required'
                      : null,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active Owner'),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(existing == null ? 'Add Owner' : 'Save Changes'),
        ),
      ],
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.existing;
    final owner = OwnerModel(
      id: existing?.id ?? 'own-${DateTime.now().microsecondsSinceEpoch}',
      panchayatId: widget.store.panchayatId,
      name: _nameController.text.trim(),
      mobileNumber: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      registrationDetails: _registrationController.text.trim(),
      isActive: _isActive,
      contactPerson: _contactController.text.trim(),
      panchayatName: _panchayatController.text.trim(),
    );
    if (existing == null) {
      widget.store.addOwner(owner);
    } else {
      widget.store.updateOwner(owner);
    }
    Navigator.of(context).pop();
  }

  String? _validatePhone(String? value) {
    final phone = (value ?? '').trim();
    return RegExp(r'^(?:\+?91[\s-]?)?[6-9]\d{9}$').hasMatch(phone)
        ? null
        : 'Enter a valid 10-digit Indian mobile number';
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
        ? null
        : 'Enter a valid email address';
  }
}
