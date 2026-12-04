import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/trip_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Trip Assignment module with 7-stage lifecycle and availability validation.
class TripAssignmentPage extends StatefulWidget {
  const TripAssignmentPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<TripAssignmentPage> createState() => _TripAssignmentPageState();
}

class _TripAssignmentPageState extends State<TripAssignmentPage> {
  final _searchController = TextEditingController();
  TripStatus? _statusFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.trips.where((t) {
      final matchesQuery = query.isEmpty ||
          t.tripCode.toLowerCase().contains(query) ||
          t.vehicleNumber.toLowerCase().contains(query) ||
          t.driverName.toLowerCase().contains(query) ||
          t.collectionLocation.toLowerCase().contains(query);
      final matchesStatus = _statusFilter == null || t.status == _statusFilter;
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
                        hintText: 'Search Trip ID, vehicle, driver...',
                        prefixIcon: Icon(Icons.search, size: 18),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<TripStatus?>(
                      initialValue: _statusFilter,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('All Statuses')),
                        ...TripStatus.values.map(
                          (s) =>
                              DropdownMenuItem(value: s, child: Text(s.label)),
                        ),
                      ],
                      onChanged: (v) => setState(() => _statusFilter = v),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _openAssignmentForm(context),
                icon: const Icon(Icons.assignment_add, size: 18),
                label: const Text('Create Trip Assignment'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No trip assignments match your filter',
          emptyIcon: Icons.assignment_outlined,
          columns: const [
            DataColumn(label: Text('Trip ID')),
            DataColumn(label: Text('Vehicle & Driver')),
            DataColumn(label: Text('Collection Location')),
            DataColumn(label: Text('Disposal Point')),
            DataColumn(label: Text('Scheduled')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((t) {
            return DataRow(cells: [
              DataCell(Text(t.tripCode,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
              DataCell(Text('${t.vehicleNumber}\n${t.driverName}',
                  style: const TextStyle(fontSize: 12))),
              DataCell(Text(t.collectionLocation)),
              DataCell(Text(t.disposalLocationName)),
              DataCell(Text(AppFormatters.formatDateTime(t.scheduledAt))),
              DataCell(StatusBadge(
                label: t.status.label,
                tone: AppFormatters.tripStatusTone(t.status),
              )),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'View Trip Details',
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    onPressed: () => _showTripDetails(context, t),
                  ),
                  if (t.status == TripStatus.assigned) ...[
                    IconButton(
                      tooltip: 'Edit Pending Assignment',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () =>
                          _openAssignmentForm(context, existing: t),
                    ),
                    IconButton(
                      tooltip: 'Cancel Assignment',
                      icon: const Icon(Icons.cancel_outlined,
                          size: 18, color: AppTheme.criticalRed),
                      onPressed: () => _confirmCancel(context, t),
                    ),
                  ],
                ],
              )),
            ]);
          }).toList(),
        ),
      ],
    );
  }

  void _showTripDetails(BuildContext context, TripModel t) {
    CommonDialog.showInfo(
      context,
      title: 'Trip Assignment — ${t.tripCode}',
      details: [
        MapEntry('Trip ID', t.tripCode),
        MapEntry('Vehicle', t.vehicleNumber),
        MapEntry('Driver', t.driverName),
        MapEntry('Collection Location', t.collectionLocation),
        MapEntry('Disposal Destination', t.disposalLocationName),
        MapEntry('Scheduled At', AppFormatters.formatDateTime(t.scheduledAt)),
        MapEntry('Current Status', '${t.status.label} (${t.progressPercent}%)'),
        MapEntry('Instructions', t.instructions),
      ],
    );
  }

  Future<void> _confirmCancel(BuildContext context, TripModel t) async {
    final ok = await CommonDialog.confirm(
      context,
      title: 'Cancel Trip Assignment',
      message: 'Cancel pending trip ${t.tripCode} for ${t.vehicleNumber}?',
      confirmLabel: 'Cancel Trip',
      isDestructive: true,
    );
    if (ok && context.mounted) {
      widget.store.cancelTripAssignment(t.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Trip ${t.tripCode} cancelled.')),
      );
    }
  }

  Future<void> _openAssignmentForm(BuildContext context,
      {TripModel? existing}) async {
    if (widget.store.vehicles.isEmpty ||
        widget.store.drivers.isEmpty ||
        widget.store.disposalLocations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add at least one Vehicle, Driver, and Disposal Point before assigning a trip.',
          ),
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    var nextCodeNum = 105 + widget.store.trips.length;
    final usedCodes = widget.store.trips.map((t) => t.tripCode.toUpperCase()).toSet();
    final rawCode = widget.store.panchayatCode
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final tag = rawCode.length >= 3
        ? rawCode.substring(0, 3)
        : (widget.store.panchayatId.contains('chengalpattu') ? 'CGL' : 'TRP');
    final uniqSuffix =
        (DateTime.now().millisecondsSinceEpoch % 9000 + 1000).toString();
    var suggestedCode = 'TRP-$tag-$nextCodeNum';
    if (widget.store.panchayatId != 'chengalpattu-panchayat-01' ||
        usedCodes.contains(suggestedCode)) {
      suggestedCode = 'TRP-$tag-$uniqSuffix';
    }
    final tripCodeCtrl = TextEditingController(
      text: existing?.tripCode ?? suggestedCode,
    );
    final collectionCtrl =
        TextEditingController(text: existing?.collectionLocation ?? '');
    final collectionLatCtrl = TextEditingController(
      text: (existing?.collectionLat ?? 12.6921).toStringAsFixed(4),
    );
    final collectionLngCtrl = TextEditingController(
      text: (existing?.collectionLng ?? 79.9760).toStringAsFixed(4),
    );
    final instCtrl = TextEditingController(
        text: existing?.instructions ??
            'Collect septage and dispose only at assigned FSTP.');

    var selectedVehicleId =
        existing?.vehicleId ?? widget.store.vehicles.first.id;
    final initialVehicle = widget.store.vehicles.firstWhere(
      (v) => v.id == selectedVehicleId,
      orElse: () => widget.store.vehicles.first,
    );
    var selectedDriverId = existing?.driverId ??
        (initialVehicle.assignedDriverId != null &&
                widget.store.drivers
                    .any((d) => d.id == initialVehicle.assignedDriverId)
            ? initialVehicle.assignedDriverId!
            : widget.store.drivers.first.id);
    var selectedDisposalId =
        existing?.disposalLocationId ?? widget.store.disposalLocations.first.id;
    var scheduledDate = existing?.scheduledAt ?? DateTime.now();
    var scheduledTime = TimeOfDay.fromDateTime(scheduledDate);
    String? validationError;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null
              ? 'Create Trip Assignment'
              : 'Edit Pending Assignment'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (validationError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.criticalRedBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppTheme.criticalRed.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          validationError!,
                          style: const TextStyle(
                            color: AppTheme.criticalRed,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: tripCodeCtrl,
                      decoration: const InputDecoration(labelText: 'Trip ID *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Trip ID is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedVehicleId,
                      decoration:
                          const InputDecoration(labelText: 'Select Vehicle *'),
                      items: widget.store.vehicles
                          .map((v) => DropdownMenuItem(
                                value: v.id,
                                child: Text(
                                    '${v.registrationNumber} (${v.status.label})'),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id != null) {
                          setDialogState(() {
                            selectedVehicleId = id;
                            final veh = widget.store.vehicles
                                .firstWhere((v) => v.id == id);
                            if (veh.assignedDriverId != null &&
                                widget.store.drivers
                                    .any((d) => d.id == veh.assignedDriverId)) {
                              selectedDriverId = veh.assignedDriverId!;
                            }
                            validationError = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDriverId,
                      decoration:
                          const InputDecoration(labelText: 'Select Driver *'),
                      items: widget.store.drivers
                          .map((d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(
                                    '${d.name} (${d.employmentStatus.label})'),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id != null) {
                          setDialogState(() {
                            selectedDriverId = id;
                            validationError = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: collectionCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Collection Location *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Collection location is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: collectionLatCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Client Latitude (Geofence)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: collectionLngCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Client Longitude (Geofence)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDisposalId,
                      decoration: const InputDecoration(
                          labelText: 'Assigned Disposal Location *'),
                      items: widget.store.disposalLocations
                          .map((l) => DropdownMenuItem(
                                value: l.id,
                                child: Text(
                                    '${l.name}${l.isOperational ? '' : ' (Inactive)'}'),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id != null) {
                          setDialogState(() {
                            selectedDisposalId = id;
                            validationError = null;
                          });
                        }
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
                                initialDate: scheduledDate,
                                firstDate: DateTime(2025),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setDialogState(() => scheduledDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                                'Date: ${AppFormatters.formatDate(scheduledDate)}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: scheduledTime,
                              );
                              if (picked != null) {
                                setDialogState(() => scheduledTime = picked);
                              }
                            },
                            icon: const Icon(Icons.access_time, size: 16),
                            label: Text('Time: ${scheduledTime.format(ctx)}'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: instCtrl,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Instructions'),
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
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      if (existing == null) {
                        final err = widget.store.validateTripAssignment(
                          vehicleId: selectedVehicleId,
                          driverId: selectedDriverId,
                          disposalLocationId: selectedDisposalId,
                        );
                        if (err != null) {
                          setDialogState(() => validationError = err);
                          return;
                        }
                      }
                      final vehicle = widget.store.vehicles
                          .firstWhere((v) => v.id == selectedVehicleId);
                      final driver = widget.store.drivers
                          .firstWhere((d) => d.id == selectedDriverId);
                      final disp = widget.store.disposalLocations
                          .firstWhere((l) => l.id == selectedDisposalId);
                      final dt = DateTime(
                        scheduledDate.year,
                        scheduledDate.month,
                        scheduledDate.day,
                        scheduledTime.hour,
                        scheduledTime.minute,
                      );

                      final model = TripModel(
                        id: existing?.id ??
                            'trip-${DateTime.now().millisecondsSinceEpoch}',
                        panchayatId: widget.store.panchayatId,
                        tripCode: tripCodeCtrl.text.trim(),
                        vehicleId: vehicle.id,
                        vehicleNumber: vehicle.registrationNumber,
                        driverId: driver.id,
                        driverName: driver.name,
                        collectionLocation: collectionCtrl.text.trim(),
                        collectionLat:
                            double.tryParse(collectionLatCtrl.text.trim()),
                        collectionLng:
                            double.tryParse(collectionLngCtrl.text.trim()),
                        disposalLocationId: disp.id,
                        disposalLocationName: disp.name,
                        scheduledAt: dt,
                        status: existing?.status ?? TripStatus.assigned,
                        instructions: instCtrl.text.trim(),
                        progressPercent: existing?.progressPercent ?? 10,
                      );
                      setDialogState(() => saving = true);
                      final saveErr = existing == null
                          ? await widget.store.createTripAssignmentAsync(model)
                          : await widget.store.updateTripAssignmentAsync(model);
                      if (!ctx.mounted) return;
                      if (saveErr != null) {
                        setDialogState(() {
                          saving = false;
                          validationError = saveErr;
                        });
                        return;
                      }
                      Navigator.of(ctx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Trip ${model.tripCode} assigned to ${vehicle.registrationNumber} (${driver.name}).',
                            ),
                          ),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(existing == null ? 'Assign Trip' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}
