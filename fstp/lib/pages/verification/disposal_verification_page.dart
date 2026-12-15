import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/fstp_config.dart';
import '../../core/theme/fstp_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_model.dart';
import '../../models/visit_model.dart';
import '../../services/fstp_repository.dart';
import '../../services/fstp_store.dart';
import '../../services/payment_gateway.dart';
import '../../widgets/fstp_widgets.dart';

/// Step 5 - Payment. Shows the QR for the Admin-set amount, waits for the
/// payment result, and finishes the visit (which also closes the driver's trip).
///
/// MONEY RULES
///  * The amount comes from the Admin tariff. It is shown here but there is no
///    way to type or change it.
///  * Payment is only treated as done when the gateway reports PAID. A screen
///    that merely "looks" paid never completes a visit.
///  * Double taps cannot create a second order (store busy flag + one pending
///    order per visit).
class PaymentVerificationPage extends StatefulWidget {
  const PaymentVerificationPage({
    super.key,
    required this.store,
    required this.visitId,
  });

  final FstpStore store;
  final String visitId;

  @override
  State<PaymentVerificationPage> createState() =>
      _PaymentVerificationPageState();
}

class _PaymentVerificationPageState extends State<PaymentVerificationPage> {
  PaymentOrder? _order;
  Timer? _poll;
  bool _starting = true;
  bool _acting = false;
  bool _polling = false;
  String? _error;

  FstpStore get store => widget.store;
  Visit? get _visit => store.visitById(widget.visitId);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final v = _visit;
      if (v == null) {
        _error = 'This visit could not be found.';
      } else if (v.status == VisitStatus.arrived ||
          v.status == VisitStatus.paymentPending) {
        _order = await store.beginPayment(v.id);
        _startPolling();
      } else if (v.status == VisitStatus.paid) {
        // Paid but not finished yet: finish it now.
        await store.refreshPayment(v.id);
      }
    } on FstpException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Something went wrong. Check the network and try again.';
    }
    if (mounted) setState(() => _starting = false);
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(FstpConfig.paymentPollInterval, (_) => _check());
  }

  Future<void> _check({bool manual = false}) async {
    if (_polling) return;
    final v = _visit;
    if (v == null || v.status != VisitStatus.paymentPending) return;
    _polling = true;
    try {
      final next = await store.refreshPayment(v.id, manual: manual);
      if (!mounted) return;
      if (!next.isOpen || next.status == VisitStatus.paymentFailed) {
        _poll?.cancel();
      }
      if (manual) {
        showSnack(
          context,
          switch (next.paymentState) {
            PaymentState.paid => 'Payment received.',
            PaymentState.failed => 'Payment failed.',
            _ => 'Payment is still pending.',
          },
          error: next.paymentState == PaymentState.failed,
        );
      }
    } on FstpException catch (e) {
      if (manual && mounted) showSnack(context, e.message, error: true);
    } catch (_) {
      if (manual && mounted) {
        showSnack(context, 'Could not check. Try again.', error: true);
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_acting) return;
    setState(() {
      _acting = true;
      _error = null;
    });
    try {
      await action();
    } on FstpException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _test(TestResult r) => _run(() async {
        await store.applyTestResult(widget.visitId, r);
        final v = _visit;
        if (mounted && v != null && v.paymentState == PaymentState.failed) {
          _poll?.cancel();
        }
      });

  Future<void> _retry() => _run(() async {
        _order = await store.retryPayment(widget.visitId);
        _startPolling();
      });

  Future<void> _cancel() async {
    final reason = await showReasonDialog(
      context,
      title: 'Cancel this visit?',
      message: 'The vehicle will not be accepted. A reason is required and is '
          'saved in the log.',
      presets: const [
        'Driver refused to pay',
        'Wrong vehicle scanned',
        'Vehicle left the gate',
        'Payment problem',
      ],
      confirmLabel: 'Cancel visit',
    );
    if (reason == null || !mounted) return;
    await _run(() async {
      await store.cancelVisit(widget.visitId, reason);
      _poll?.cancel();
      if (mounted) {
        showSnack(context, 'Visit cancelled.');
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final v = _visit;
        return Scaffold(
          appBar: AppBar(
            title: Text(v == null ? 'Payment' : v.vehicleNumber),
          ),
          body: _starting
              ? const Center(child: CircularProgressIndicator())
              : v == null
                  ? const EmptyState(
                      icon: Icons.error_outline,
                      title: 'Visit not found',
                    )
                  : _body(v),
        );
      },
    );
  }

  Widget _body(Visit v) {
    final done = v.status == VisitStatus.completed;
    final cancelled = v.status == VisitStatus.cancelled;
    final failed = v.status == VisitStatus.paymentFailed ||
        v.paymentState == PaymentState.failed;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _VisitHeader(visit: v),
        const SizedBox(height: 14),
        if (_error != null) ...[
          InfoBanner(text: _error!, tone: PillTone.critical),
          const SizedBox(height: 12),
        ],
        if (done)
          _SuccessCard(visit: v)
        else if (cancelled)
          InfoBanner(
            tone: PillTone.neutral,
            title: 'Visit cancelled',
            text: v.cancelReason ?? '',
          )
        else if (failed)
          _failedCard(v)
        else
          _qrCard(v),
        const SizedBox(height: 14),
        if (done || cancelled)
          FilledButton.icon(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.home_outlined),
            label: const Text('Back to gate'),
          )
        else ...[
          if (v.status == VisitStatus.paymentPending)
            OutlinedButton.icon(
              onPressed: _acting ? null : () => _run(() => _check(manual: true)),
              icon: const Icon(Icons.sync),
              label: const Text('Check payment status'),
            ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _acting ? null : _cancel,
            style: TextButton.styleFrom(foregroundColor: FstpColors.criticalRed),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancel visit (reason required)'),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _qrCard(Visit v) {
    final order = _order;
    final amount = order?.amountPaise ?? v.amountPaise;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (store.testMode) ...[
          const InfoBanner(
            tone: PillTone.warning,
            title: 'TEST PAYMENT',
            text: 'No real money moves. This QR cannot be paid by a real UPI '
                'app. Use the test buttons below to simulate the result.',
          ),
          const SizedBox(height: 12),
        ],
        AmountCard(
          amountPaise: amount,
          caption: 'Driver pays exactly',
          isTest: store.testMode,
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const Text(
                  'Driver: scan this QR to pay',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                if (order == null)
                  const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: FstpColors.cardBorder),
                    ),
                    child: QrImageView(
                      data: order.qrPayload,
                      size: 220,
                      backgroundColor: Colors.white,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Waiting for payment...',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (order != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Order ${order.orderId}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11.5, color: FstpColors.subtleLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (store.testMode && order != null) ...[
          const SizedBox(height: 14),
          SectionCard(
            title: 'Test controls (testing only)',
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Simulates what the payment gateway would report after the '
                  'driver pays.',
                  style: TextStyle(fontSize: 12.5, color: FstpColors.subtleLabel),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: FstpColors.successGreen,
                          minimumSize: const Size(0, 46),
                        ),
                        onPressed: _acting ? null : () => _test(TestResult.success),
                        child: const Text('Success'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: FstpColors.criticalRed,
                          minimumSize: const Size(0, 46),
                        ),
                        onPressed: _acting ? null : () => _test(TestResult.failed),
                        child: const Text('Failed'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: FstpColors.warningOrange,
                          minimumSize: const Size(0, 46),
                        ),
                        onPressed: _acting ? null : () => _test(TestResult.pending),
                        child: const Text('Pending'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _failedCard(Visit v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner(
          tone: PillTone.critical,
          title: 'Payment failed',
          text: 'The vehicle is NOT completed. Ask the driver to try again. '
              'Retry creates a fresh QR for the same amount.',
        ),
        const SizedBox(height: 12),
        AmountCard(
          amountPaise: v.amountPaise,
          caption: 'Amount still to pay',
          isTest: store.testMode,
          compact: true,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _acting ? null : _retry,
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Retry payment (new QR)'),
        ),
      ],
    );
  }
}

class _VisitHeader extends StatelessWidget {
  const _VisitHeader({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    visit.id,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                StatusPill(
                  label: visit.status.label,
                  tone: toneForVisit(visit.status),
                ),
              ],
            ),
            const Divider(height: 18),
            KeyValueRow(label: 'Driver', value: visit.driverName),
            KeyValueRow(label: 'Reached', value: Fmt.dateTime(visit.reachTime)),
            KeyValueRow(
              label: 'Quantity',
              value: visit.quantityLitres == null
                  ? '-'
                  : '${visit.quantityLitres} L',
            ),
            if (visit.tripCode != null)
              KeyValueRow(label: 'Driver trip', value: visit.tripCode!),
          ],
        ),
      ),
    );
  }
}

class _SuccessCard extends StatelessWidget {
  const _SuccessCard({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: FstpColors.successGreenBg,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.check_circle,
                size: 64, color: FstpColors.successGreen),
            const SizedBox(height: 10),
            const Text(
              'Payment received',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              visit.amountPaise == null ? '' : Fmt.rupees(visit.amountPaise!),
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: FstpColors.successGreen,
              ),
            ),
            const SizedBox(height: 10),
            KeyValueRow(label: 'Reference', value: visit.transactionRef ?? '-'),
            KeyValueRow(label: 'Paid at', value: Fmt.dateTime(visit.paymentTime)),
            KeyValueRow(label: 'Finished', value: Fmt.dateTime(visit.finishTime)),
            const SizedBox(height: 8),
            InfoBanner(
              tone: PillTone.success,
              icon: Icons.verified_outlined,
              text: visit.tripCode != null
                  ? 'Visit completed. Driver trip ${visit.tripCode} is now '
                      'closed in the driver\'s app, and Admin can see this '
                      'payment.'
                  : 'Visit completed. Admin can see this payment.',
            ),
          ],
        ),
      ),
    );
  }
}
