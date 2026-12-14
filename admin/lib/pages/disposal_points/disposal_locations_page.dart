import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/disposal_location_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Authorised Sewage Disposal Locations module with coordinates, geofence, and map placeholder.
class DisposalLocationsPage extends StatefulWidget {
  const DisposalLocationsPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<DisposalLocationsPage> createState() => _DisposalLocationsPageState();
}

class _DisposalLocationsPageState extends State<DisposalLocationsPage> {
  final _searchController = TextEditingController();
  DisposalLocationModel? _selectedLocation;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.disposalLocations.where((l) {
      return query.isEmpty ||
          l.name.toLowerCase().contains(query) ||
          l.address.toLowerCase().contains(query) ||
          l.contactPerson.toLowerCase().contains(query);
    }).toList();

    final preview = _selectedLocation ??
        (filtered.isNotEmpty ? filtered.first : null);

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
              SizedBox(
                width: 300,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search disposal point, address, contact...',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openLocationForm(context),
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: const Text('Add Disposal Point'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.warningOrangeBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppTheme.warningOrange.withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 18,
                color: AppTheme.warningOrange,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Maraimalai Nagar demo service area. Sample coordinates and radius fences are illustrative only; confirm authorised disposal sites and GPS coordinates with the local authority. These site fences are not the panchayat boundary.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.warningOrange,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Map placeholder prepared for future Google Maps integration
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.contentSectionBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlueLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.map_outlined,
                  size: 34,
                  color: AppTheme.primaryBlue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Maraimalai Nagar FSTP Sites (Illustrative)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview == null
                          ? 'Select a disposal point to preview coordinates and geofence radius.'
                          : '${preview.name} • Lat: ${preview.latitude.toStringAsFixed(4)}, Lng: ${preview.longitude.toStringAsFixed(4)} • Geofence Radius: ${preview.geofenceRadiusMeters.toInt()} m',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        DataTableWidget(
          emptyTitle: 'No FSTP / disposal sites found',
          emptyIcon: Icons.pin_drop_outlined,
          columns: const [
            DataColumn(label: Text('Disposal Point Name')),
            DataColumn(label: Text('Coordinates & Geofence')),
            DataColumn(label: Text('Contact Person')),
            DataColumn(label: Text('FSTP Login')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((l) {
            return DataRow(
              onSelectChanged: (_) => setState(() => _selectedLocation = l),
              cells: [
                DataCell(Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(l.address,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppTheme.textSecondary)),
                  ],
                )),
                DataCell(Text(
                  '${l.latitude.toStringAsFixed(4)}, ${l.longitude.toStringAsFixed(4)}\nRadius: ${l.geofenceRadiusMeters.toInt()} m',
                  style: const TextStyle(fontSize: 12),
                )),
                DataCell(Text('${l.contactPerson}\n${l.contactNumber}',
                    style: const TextStyle(fontSize: 12))),
                DataCell(Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.loginId.isEmpty ? 'Login ID not set' : l.loginId),
                    Text(
                      !l.loginEnabled
                          ? 'Deactivated'
                          : l.passwordResetRequired
                              ? 'Password setup required'
                              : 'Enabled',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ],
                )),
                DataCell(StatusBadge(
                  label: l.isOperational ? 'Operational' : 'Inactive',
                  tone: l.isOperational ? BadgeTone.success : BadgeTone.neutral,
                )),
                DataCell(Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'View Details & Associated Trips',
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      onPressed: () => _showLocationDetails(context, l),
                    ),
                    IconButton(
                      tooltip: 'Edit Disposal Point',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => _openLocationForm(context, existing: l),
                    ),
                    IconButton(
                      tooltip: 'Reset FSTP password',
                      icon: const Icon(Icons.key_outlined, size: 18),
                      onPressed: () => _manageLogin(context, l, reset: true),
                    ),
                    IconButton(
                      tooltip: l.loginEnabled
                          ? 'Deactivate FSTP login'
                          : 'Activate FSTP login',
                      icon: Icon(
                        l.loginEnabled
                            ? Icons.person_off_outlined
                            : Icons.person_add_alt_1_outlined,
                        size: 18,
                      ),
                      onPressed: () => _manageLogin(context, l, reset: false),
                    ),
                    IconButton(
                      tooltip: l.isOperational ? 'Deactivate' : 'Activate',
                      icon: Icon(
                        l.isOperational
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        size: 18,
                        color: l.isOperational
                            ? AppTheme.warningOrange
                            : AppTheme.successGreen,
                      ),
                      onPressed: () async {
                        final ok = await CommonDialog.confirm(
                          context,
                          title: l.isOperational
                              ? 'Deactivate Disposal Point'
                              : 'Activate Disposal Point',
                          message:
                              'Change operational status for "${l.name}"?',
                        );
                        if (ok) {
                          widget.store.toggleDisposalLocationStatus(l.id);
                        }
                      },
                    ),
                  ],
                )),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _manageLogin(
    BuildContext context,
    DisposalLocationModel location, {
    required bool reset,
  }) async {
    final enabling = !location.loginEnabled && !reset;
    final ok = await CommonDialog.confirm(
      context,
      title: reset
          ? 'Request FSTP Password Reset'
          : enabling
              ? 'Activate FSTP Login'
              : 'Deactivate FSTP Login',
      message: reset
          ? 'Mark ${location.loginId} as requiring a password reset? No password will be displayed or stored.'
          : '${enabling ? 'Allow' : 'Block'} sign-in for ${location.loginId}?',
      confirmLabel: reset ? 'Request Reset' : enabling ? 'Activate' : 'Deactivate',
    );
    if (!ok || !context.mounted) return;
    if (reset) {
      widget.store.requestDisposalPasswordReset(location.id);
    } else {
      widget.store.setDisposalLoginEnabled(location.id, enabling);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          reset
              ? 'Password reset marked. Connect an authentication service to issue it securely.'
              : 'FSTP login ${enabling ? 'activated' : 'deactivated'}.',
        ),
      ),
    );
  }

  void _showLocationDetails(BuildContext context, DisposalLocationModel l) {
    final trips = widget.store.tripsForDisposalLocation(l.id);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Address: ${l.address}'),
                Text('FSTP Login ID: ${l.loginId}'),
                Text(
                    'Login status: ${l.loginEnabled ? 'Enabled' : 'Deactivated'}'),
                Text(
                    'Coordinates: ${l.latitude.toStringAsFixed(5)}, ${l.longitude.toStringAsFixed(5)}'),
                Text('Geofence Radius: ${l.geofenceRadiusMeters.toInt()} metres'),
                Text('Contact: ${l.contactPerson} (${l.contactNumber})'),
                Text(
                    'Status: ${l.isOperational ? 'Operational' : 'Inactive'}'),
                const SizedBox(height: 6),
                Text('Instructions: ${l.instructions}'),
                const Divider(height: 24),
                Text('Associated Trips (${trips.length})',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (trips.isEmpty)
                  const Text('No trips assigned to this disposal point.')
                else
                  ...trips.take(5).map(
                        (t) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${t.tripCode} • ${t.vehicleNumber}'),
                          subtitle:
                              Text('${t.driverName} • ${t.collectionLocation}'),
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

  Future<void> _openLocationForm(BuildContext context,
      {DisposalLocationModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final latCtrl =
        TextEditingController(text: (existing?.latitude ?? 12.8000).toString());
    final lngCtrl = TextEditingController(
        text: (existing?.longitude ?? 80.0230).toString());
    final radiusCtrl = TextEditingController(
        text: (existing?.geofenceRadiusMeters ?? 150).toInt().toString());
    final contactCtrl =
        TextEditingController(text: existing?.contactPerson ?? '');
    final phoneCtrl =
        TextEditingController(text: existing?.contactNumber ?? '');
    final instCtrl = TextEditingController(text: existing?.instructions ?? '');
    final loginIdCtrl = TextEditingController(
      text: existing?.loginId ??
          'FSTP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
    var isOperational = existing?.isOperational ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null
              ? 'Add FSTP / Disposal Site'
              : 'Edit FSTP / Disposal Site'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                          labelText: 'FSTP / Disposal Site Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Name is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Location Address *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Address is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: latCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Latitude *'),
                            validator: (v) {
                              final value = double.tryParse(v ?? '');
                              return value == null || value < -90 || value > 90
                                  ? 'Latitude must be between -90 and 90'
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: lngCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Longitude *'),
                            validator: (v) {
                              final value = double.tryParse(v ?? '');
                              return value == null || value < -180 || value > 180
                                  ? 'Longitude must be between -180 and 180'
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: radiusCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Geofence (m) *'),
                            validator: (v) {
                              final r = double.tryParse(v ?? '');
                              return (r == null || r <= 0)
                                  ? 'Invalid radius'
                                  : null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: contactCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Contact Person *'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Contact required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: phoneCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Contact Number *'),
                            validator: (v) =>
                                !RegExp(r'^\d{10}$').hasMatch((v ?? '').trim())
                                ? 'Enter a 10-digit phone number'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: instCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Additional Instructions'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: loginIdCtrl,
                      decoration:
                          const InputDecoration(labelText: 'FSTP Login ID *'),
                      validator: (value) {
                        final loginId = (value ?? '').trim();
                        if (loginId.isEmpty) return 'Login ID is required';
                        if (widget.store.disposalLocations.any((location) =>
                            location.id != existing?.id &&
                            location.loginId.toLowerCase() ==
                                loginId.toLowerCase())) {
                          return 'This login ID is already in use';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'A temporary password must be issued by the connected authentication service. Passwords are never stored or shown in this demo.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Operational Status'),
                      value: isOperational,
                      onChanged: (v) => setDialogState(() => isOperational = v),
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
                final model = DisposalLocationModel(
                  id: existing?.id ??
                      'disp-${DateTime.now().millisecondsSinceEpoch}',
                  panchayatId: widget.store.panchayatId,
                  name: nameCtrl.text.trim(),
                  address: addressCtrl.text.trim(),
                  latitude: double.parse(latCtrl.text.trim()),
                  longitude: double.parse(lngCtrl.text.trim()),
                  geofenceRadiusMeters: double.parse(radiusCtrl.text.trim()),
                  contactPerson: contactCtrl.text.trim(),
                  contactNumber: phoneCtrl.text.trim(),
                  isOperational: isOperational,
                  instructions: instCtrl.text.trim(),
                  loginId: loginIdCtrl.text.trim(),
                  loginEnabled: existing?.loginEnabled ?? true,
                  passwordResetRequired:
                      existing?.passwordResetRequired ?? true,
                );
                if (existing == null) {
                  widget.store.addDisposalLocation(model);
                } else {
                  widget.store.updateDisposalLocation(model);
                }
                Navigator.of(ctx).pop();
              },
              child: Text(
                  existing == null ? 'Add FSTP / Disposal Site' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}
