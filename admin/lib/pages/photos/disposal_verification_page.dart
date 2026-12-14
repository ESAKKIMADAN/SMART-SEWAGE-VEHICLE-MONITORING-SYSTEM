import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/trip_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Disposal Verification module (demonstration sample photos & manual review).
class DisposalVerificationPage extends StatefulWidget {
  const DisposalVerificationPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<DisposalVerificationPage> createState() =>
      _DisposalVerificationPageState();
}

class _DisposalVerificationPageState extends State<DisposalVerificationPage> {
  DisposalVerificationStatus? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final records = widget.store.trips.where((t) {
      if (!t.hasDisposalPhoto) return false;
      return _filterStatus == null || t.verificationStatus == _filterStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.infoBlueBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.25)),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_user_outlined,
                  size: 18, color: AppTheme.infoBlue),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'DEMONSTRATION RECORDS: Sample photos and coordinates are placeholders for UI review. System does not claim automated GPS or photo authenticity verification.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.infoBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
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
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<DisposalVerificationStatus?>(
                  initialValue: _filterStatus,
                  decoration: const InputDecoration(
                      labelText: 'Filter Verification Status'),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('All Records')),
                    ...DisposalVerificationStatus.values.map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _filterStatus = v),
                ),
              ),
              Text(
                '${records.length} verification record(s)',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No disposal verification records',
          emptyIcon: Icons.photo_library_outlined,
          columns: const [
            DataColumn(label: Text('Trip ID')),
            DataColumn(label: Text('Vehicle & Driver')),
            DataColumn(label: Text('Disposal Location')),
            DataColumn(label: Text('Photo & Timestamp')),
            DataColumn(label: Text('Sample GPS')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: records.map((t) {
            return DataRow(cells: [
              DataCell(Text(t.tripCode,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
              DataCell(Text('${t.vehicleNumber}\n${t.driverName}',
                  style: const TextStyle(fontSize: 12))),
              DataCell(Text(t.disposalLocationName)),
              DataCell(Text(
                '${t.samplePhotoTitle}\n${t.photoTimestamp != null ? AppFormatters.formatDateTime(t.photoTimestamp!) : 'N/A'}',
                style: const TextStyle(fontSize: 12),
              )),
              DataCell(Text(
                'Lat: ${t.photoLat?.toStringAsFixed(4) ?? '—'}\nLng: ${t.photoLng?.toStringAsFixed(4) ?? '—'}',
                style: const TextStyle(fontSize: 12),
              )),
              DataCell(StatusBadge(
                label: t.verificationStatus.label,
                tone: AppFormatters.verificationTone(t.verificationStatus),
              )),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showPhotoDialog(context, t),
                    icon: const Icon(Icons.photo_outlined, size: 16),
                    label: const Text('View'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Approve Disposal',
                    icon: const Icon(Icons.check_circle_outline,
                        color: AppTheme.successGreen),
                    onPressed: () => _handleDecision(
                      context,
                      t,
                      DisposalVerificationStatus.approved,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reject Disposal',
                    icon: const Icon(Icons.highlight_off,
                        color: AppTheme.criticalRed),
                    onPressed: () => _handleDecision(
                      context,
                      t,
                      DisposalVerificationStatus.rejected,
                    ),
                  ),
                ],
              )),
            ]);
          }).toList(),
        ),
      ],
    );
  }

  void _showPhotoDialog(BuildContext context, TripModel t) {
    final photoUrl = t.disposalPhotoUrl ?? '';
    final isLiveScanner = photoUrl.startsWith('live-scanner://');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Disposal Verification — ${t.tripCode}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLiveScanner)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreenBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.successGreen.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.qr_code_scanner,
                              color: AppTheme.successGreen,
                              size: 24,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Verified via Live Camera ML + Plate Scanner (No Upload)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.successGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Matched Plate: ${t.vehicleNumber}'),
                        if (t.mlLabels.isNotEmpty)
                          Text('ML Labels: ${t.mlLabels}'),
                        if (t.mlConfidence > 0)
                          Text(
                            'Confidence: ${(t.mlConfidence * 100).round()}%',
                          ),
                      ],
                    ),
                  )
                else if (photoUrl.startsWith('http') ||
                    (widget.store.isRemote && photoUrl.isNotEmpty))
                  FutureBuilder<String?>(
                    future: photoUrl.startsWith('http')
                        ? Future.value(photoUrl)
                        : widget.store.signedPhotoUrl(photoUrl),
                    builder: (_, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final signed = snap.data;
                      if (signed == null) {
                        return const Text('Photo unavailable.');
                      }
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          signed,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      );
                    },
                  )
                else
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.contentSectionBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 44,
                          color: AppTheme.primaryBlue,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.samplePhotoTitle ?? 'Disposal Record',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Text('Location: ${t.disposalLocationName}'),
                Text(
                    'Timestamp: ${t.photoTimestamp != null ? AppFormatters.formatDateTime(t.photoTimestamp!) : 'N/A'}'),
                Text(
                    'GPS Coordinates: ${t.photoLat?.toStringAsFixed(5) ?? 'N/A'}, ${t.photoLng?.toStringAsFixed(5) ?? 'N/A'}'),
                if (t.mlVerified)
                  Text(
                    'ML Check: Passed (${t.mlLabels.isEmpty ? t.vehicleNumber : t.mlLabels})',
                    style: const TextStyle(
                      color: AppTheme.successGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (t.verificationRemarks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Remarks: ${t.verificationRemarks}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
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

  Future<void> _handleDecision(
    BuildContext context,
    TripModel t,
    DisposalVerificationStatus decision,
  ) async {
    final remarksCtrl = TextEditingController(text: t.verificationRemarks);
    final isApprove = decision == DisposalVerificationStatus.approved;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isApprove ? 'Approve Disposal' : 'Reject Disposal'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${isApprove ? 'Approve' : 'Reject'} disposal record for ${t.tripCode} (${t.vehicleNumber})?'),
              const SizedBox(height: 12),
              TextField(
                controller: remarksCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Verification Remarks',
                  hintText: 'Enter admin verification notes...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: isApprove
                ? ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successGreen)
                : ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.criticalRed),
            onPressed: () async {
              final ok = await CommonDialog.confirm(
                ctx,
                title: 'Confirm ${isApprove ? 'Approval' : 'Rejection'}',
                message: 'Submit this verification decision for ${t.tripCode}?',
                isDestructive: !isApprove,
              );
              if (ok && ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: Text(isApprove ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      widget.store.verifyDisposal(
        tripId: t.id,
        status: decision,
        remarks: remarksCtrl.text.trim(),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Trip ${t.tripCode} marked as ${decision.label}.'),
        ),
      );
    }
  }
}
