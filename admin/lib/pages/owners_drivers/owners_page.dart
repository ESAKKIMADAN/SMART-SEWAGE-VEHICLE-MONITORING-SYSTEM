import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/owner_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Owner Management module: Add, Edit, View Details, Search, Filter, Associated Vehicles.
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
      final matchesQuery = query.isEmpty ||
          o.name.toLowerCase().contains(query) ||
          o.mobileNumber.toLowerCase().contains(query) ||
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
                      decoration: const InputDecoration(labelText: 'Filter'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('All Owners')),
                        DropdownMenuItem(value: true, child: Text('Active Only')),
                        DropdownMenuItem(
                            value: false, child: Text('Inactive Only')),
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
            DataColumn(label: Text('Owner Name')),
            DataColumn(label: Text('Contact')),
            DataColumn(label: Text('Registration Details')),
            DataColumn(label: Text('Associated Vehicles')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((o) {
            final assoc = widget.store.vehiclesForOwner(o.id);
            return DataRow(cells: [
              DataCell(Text(o.name,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(Text('${o.mobileNumber}\n${o.email}',
                  style: const TextStyle(fontSize: 12))),
              DataCell(Text(o.registrationDetails)),
              DataCell(Text('${assoc.length} vehicle(s)')),
              DataCell(StatusBadge(
                label: o.isActive ? 'Active' : 'Inactive',
                tone: o.isActive ? BadgeTone.success : BadgeTone.neutral,
              )),
              DataCell(Row(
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
                ],
              )),
            ]);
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
        title: Text(o.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mobile: ${o.mobileNumber}'),
                Text('Email: ${o.email}'),
                Text('Address: ${o.address}'),
                Text('Registration: ${o.registrationDetails}'),
                const Divider(height: 24),
                Text('Associated Vehicles (${assoc.length})',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (assoc.isEmpty)
                  const Text('No vehicles registered under this owner.')
                else
                  ...assoc.map(
                    (v) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.local_shipping_outlined),
                      title: Text(v.registrationNumber),
                      subtitle: Text(
                          '${v.vehicleType} • ${v.capacityLitres}L • ${v.status.label}'),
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

  Future<void> _openOwnerForm(BuildContext context,
      {OwnerModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.mobileNumber ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final regCtrl =
        TextEditingController(text: existing?.registrationDetails ?? '');
    var isActive = existing?.isActive ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Vehicle Owner' : 'Edit Owner'),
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
                      decoration:
                          const InputDecoration(labelText: 'Owner Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Owner name is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Mobile Number *'),
                      validator: (v) => (v == null || v.trim().length < 10)
                          ? 'Enter a valid mobile number'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'Email *'),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Enter a valid email'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Address *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Address is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: regCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Registration Details *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Registration details are required'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active Owner'),
                      value: isActive,
                      onChanged: (val) => setDialogState(() => isActive = val),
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
                final model = OwnerModel(
                  id: existing?.id ??
                      'own-${DateTime.now().millisecondsSinceEpoch}',
                  panchayatId: widget.store.panchayatId,
                  name: nameCtrl.text.trim(),
                  mobileNumber: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  address: addressCtrl.text.trim(),
                  registrationDetails: regCtrl.text.trim(),
                  isActive: isActive,
                );
                if (existing == null) {
                  widget.store.addOwner(model);
                } else {
                  widget.store.updateOwner(model);
                }
                Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Add Owner' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}
