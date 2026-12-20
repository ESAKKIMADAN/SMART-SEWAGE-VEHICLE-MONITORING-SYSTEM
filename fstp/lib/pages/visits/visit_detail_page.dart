import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/visit_model.dart';
import '../../services/fstp_store.dart';
import '../../widgets/fstp_widgets.dart';
import '../logs/treatment_logs_page.dart';
import '../verification/disposal_verification_page.dart';

/// Everything saved for one visit: arrival details, photo, payment and the
/// activity timeline.
class VisitDetailPage extends StatefulWidget {
  const VisitDetailPage({super.key, required this.store, required this.visitId});

  final FstpStore store;
  final String visitId;

  @override
  State<VisitDetailPage> createState() => _VisitDetailPageState();
}

class _VisitDetailPageState extends State<VisitDetailPage> {
  late Future<List<VisitLog>> _logs = widget.store.logsForVisit(widget.visitId);
  Future<Uint8List?>? _photo;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final v = store.visitById(widget.visitId);
        if (v == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Visit')),
            body: const EmptyState(
                icon: Icons.error_outline, title: 'Visit not found'),
          );
        }
        _photo ??= v.hasPhoto ? store.photoFor(v) : null;

        return Scaffold(
          appBar: AppBar(title: Text(v.vehicleNumber)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: v.id,
                trailing: StatusPill(
                    label: v.status.label, tone: toneForVisit(v.status)),
                child: Column(
                  children: [
                    KeyValueRow(label: 'Vehicle', value: v.vehicleNumber, bold: true),
                    KeyValueRow(label: 'Driver', value: v.driverName),
                    KeyValueRow(label: 'Driver phone', value: v.driverPhone),
                    KeyValueRow(label: 'Owner', value: v.ownerName),
                    KeyValueRow(label: 'FSTP', value: v.fstpName),
                    KeyValueRow(label: 'Security', value: v.securityLoginId),
                    KeyValueRow(label: 'Reached', value: Fmt.dateTime(v.reachTime)),
                    KeyValueRow(
                      label: 'Quantity',
                      value: v.quantityLitres == null ? '-' : '${v.quantityLitres} L',
                    ),
                    KeyValueRow(label: 'Remarks', value: v.remarks),
                    if (v.tripCode != null)
                      KeyValueRow(label: 'Driver trip', value: v.tripCode!),
                    if (v.plateScanned != null)
                      KeyValueRow(
                        label: 'Plate scan',
                        value: v.plateCorrected
                            ? 'Camera read "${v.plateScanned}" - corrected by guard'
                            : 'Read by camera, confirmed by guard',
                      ),
                    if (v.createdOffline)
                      const KeyValueRow(
                          label: 'Saved', value: 'Offline, synced later'),
                  ],
                ),
              ),
              if (v.hasPhoto)
                SectionCard(
                  title: 'Vehicle photo',
                  child: FutureBuilder<Uint8List?>(
                    future: _photo,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const SizedBox(
                          height: 120,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final bytes = snap.data;
                      if (bytes == null) {
                        return const Text('Photo is not available on this device.');
                      }
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(bytes, fit: BoxFit.cover),
                      );
                    },
                  ),
                ),
              SectionCard(
                title: 'Payment',
                trailing: StatusPill(
                  label: v.paymentState.label,
                  tone: toneForPayment(v.paymentState),
                ),
                child: Column(
                  children: [
                    KeyValueRow(
                      label: 'Amount',
                      value: v.amountPaise == null ? '-' : Fmt.rupees(v.amountPaise!),
                      bold: true,
                    ),
                    KeyValueRow(label: 'Order', value: v.paymentOrderId ?? '-'),
                    KeyValueRow(label: 'Reference', value: v.transactionRef ?? '-'),
                    KeyValueRow(label: 'Paid at', value: Fmt.dateTime(v.paymentTime)),
                    KeyValueRow(label: 'Finished', value: Fmt.dateTime(v.finishTime)),
                    if (v.cancelReason != null)
                      KeyValueRow(label: 'Cancelled', value: v.cancelReason!),
                    if (v.paymentOrderId != null && store.testMode)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: InfoBanner(
                          tone: PillTone.warning,
                          text: 'TEST payment - no real money moved.',
                        ),
                      ),
                  ],
                ),
              ),
              if (v.isOpen)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) =>
                          PaymentVerificationPage(store: store, visitId: v.id),
                    )),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('Continue to payment'),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Timeline',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
              FutureBuilder<List<VisitLog>>(
                future: _logs,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final logs = snap.data ?? const <VisitLog>[];
                  if (logs.isEmpty) {
                    return const Text('No activity recorded.');
                  }
                  return Column(
                    children: [for (final l in logs) LogTile(log: l)],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
