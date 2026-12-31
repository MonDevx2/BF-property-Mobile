import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/hotel_format.dart';
import '../../models/hotel_models.dart';
import '../../providers/core_providers.dart';
import '../../widgets/hotel_widgets.dart';
import '../../widgets/qr_code_view.dart';

const _refreshEvery = Duration(seconds: 30);

bool _isRefusal(Object error) =>
    error is ApiException && error.statusCode >= 400 && error.statusCode < 500;

/// One booking: where it stands, paying the hotel, and cancelling.
class HotelBookingScreen extends ConsumerStatefulWidget {
  final String bookingId;

  const HotelBookingScreen({super.key, required this.bookingId});

  @override
  ConsumerState<HotelBookingScreen> createState() => _HotelBookingScreenState();
}

class _HotelBookingScreenState extends ConsumerState<HotelBookingScreen> {
  HotelBooking? _booking;
  bool _failed = false;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _load();
    // The guest comes back from the banking app, or is waiting for the hotel
    _lifecycle = AppLifecycleListener(onResume: _load);
    _timer = Timer.periodic(_refreshEvery, (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      final inView = state == null || state == AppLifecycleState.resumed;
      if (inView && (_booking?.isWaiting ?? false)) _load();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final booking = await ref.read(hotelRepositoryProvider).getBooking(widget.bookingId);
      if (mounted) _show(booking);
    } catch (_) {
      if (mounted && _booking == null) setState(() => _failed = true);
    }
  }

  void _show(HotelBooking booking) => setState(() {
        _booking = booking;
        _failed = false;
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final booking = _booking;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('navHotelBookings'))),
      body: booking != null
          ? RefreshIndicator(onRefresh: _load, child: _content(l10n, booking))
          : _failed
              ? HotelUnavailable(onRetry: () {
                  setState(() => _failed = false);
                  _load();
                })
              : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _content(AppLocalizations l10n, HotelBooking booking) {
    final lang = l10n.languageCode;
    final r = booking.reservation;
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Text(
          r == null ? l10n.tr('navHotels') : hotelRoomName(l10n, r.roomTypeName, r.roomTypeNameEn),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          '${formatDay(booking.checkInDate, lang)} – ${formatDay(booking.checkOutDate, lang)}',
        ),
        if (r != null) Text('${l10n.tr('hotelBookingCode')} ${r.confirmationCode}'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: HotelBadge.booking(l10n, booking),
        ),
        const SizedBox(height: 14),
        if (r == null) ...[
          HotelAlert(
            l10n.tr(booking.status == 'FAILED' ? 'hotelFailedNote' : 'hotelSendingNote'),
            isError: booking.status == 'FAILED',
          ),
          if (booking.status == 'FAILED')
            FilledButton(
              onPressed: () => context.pushReplacement('/hotels'),
              child: Text(l10n.tr('hotelSearchAgain')),
            ),
        ] else ...[
          if (r.canPay) ...[
            // A new amount or a checked slip starts the payment again from the top
            _PayPanel(
              key: ValueKey('${r.depositDue}/${r.balanceDue}/${r.hasPendingSlip}'),
              bookingId: booking.id,
              reservation: r,
              onChanged: _show,
            ),
            const SizedBox(height: 14),
          ],
          _MoneyPanel(r),
          if (r.cancellable) ...[
            const SizedBox(height: 14),
            _CancelPanel(bookingId: booking.id, reservation: r, onChanged: _show),
          ],
        ],
      ],
    );
  }
}

class _MoneyPanel extends StatelessWidget {
  final HotelReservation r;

  const _MoneyPanel(this.r);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HotelPanel(
      title: l10n.tr('hotelMoneyTitle'),
      children: [
        HotelLine(
          '${l10n.tr('hotelMoneyTotal')} (${l10n.fill('hotelNights', {'n': r.nights})})',
          formatBaht(r.totalAmount),
        ),
        HotelLine(l10n.tr('hotelMoneyPaid'), formatBaht(r.paidAmount + r.refundedAmount)),
        if (r.refundedAmount > 0)
          HotelLine(l10n.tr('hotelMoneyRefunded'), formatBaht(r.refundedAmount)),
        if (!r.isClosed)
          HotelLine(l10n.tr('hotelMoneyDue'), formatBaht(r.balanceDue), strong: true),
        if (r.isClosed && (r.closeReason ?? '').isNotEmpty)
          Text(l10n.fill('hotelCloseReason', {'reason': r.closeReason!})),
        for (final refund in r.refunds)
          if (refund.status != 'COMPLETED')
            HotelAlert(
              l10n.fill(
                refund.status == 'PENDING' ? 'hotelRefundPending' : 'hotelRefundRejected',
                {'amount': formatBaht(refund.amount)},
              ),
              isError: refund.status != 'PENDING',
            ),
        if (r.payments.isNotEmpty) ...[
          const Divider(height: 24),
          Text(l10n.tr('hotelSlipsTitle'), style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final slip in r.payments)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text([
                      formatBaht(slip.amount),
                      if (slip.sentAt != null) formatMoment(slip.sentAt!, l10n.languageCode),
                    ].join(' · ')),
                  ),
                  switch (slip.status) {
                    'PENDING' =>
                      HotelBadge(l10n.tr('hotelSlipPending'), AppTheme.statusNegotiating),
                    'FAILED' => HotelBadge(l10n.tr('hotelSlipFailed'), AppTheme.statusSold),
                    _ => HotelBadge(l10n.tr('hotelSlipCompleted'), AppTheme.statusReady),
                  },
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _PayPanel extends ConsumerStatefulWidget {
  final String bookingId;
  final HotelReservation reservation;
  final ValueChanged<HotelBooking> onChanged;

  const _PayPanel({
    super.key,
    required this.bookingId,
    required this.reservation,
    required this.onChanged,
  });

  @override
  ConsumerState<_PayPanel> createState() => _PayPanelState();
}

class _PayPanelState extends ConsumerState<_PayPanel> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  HotelPromptPayQr? _qr;
  Uint8List? _slip;
  String _slipName = '';
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The room is only kept once the deposit arrives, so that QR code needs no extra tap
    if (widget.reservation.isDepositDue && !widget.reservation.hasPendingSlip) _loadQr();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQr() async {
    try {
      final qr = await ref.read(hotelRepositoryProvider).getPromptPayQr(widget.bookingId);
      if (!mounted) return;
      setState(() {
        _qr = qr;
        _amountCtrl.text = qr.amount.toStringAsFixed(2);
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'hotelDown');
    }
  }

  Future<void> _pickSlip() async {
    // Making the picture smaller also turns an iPhone's HEIC photo into JPEG
    final picked =
        await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 90);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _slip = bytes;
      _slipName = picked.name.isEmpty ? 'slip.jpg' : picked.name;
      _error = null;
    });
  }

  Future<void> _send() async {
    final slip = _slip;
    if (slip == null || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final sent = AppLocalizations.of(context).tr('hotelSlipSent');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final booking = await ref.read(hotelRepositoryProvider).sendSlip(
            widget.bookingId,
            amount: _amountCtrl.text.trim(),
            image: slip,
            filename: _slipName,
          );
      messenger.showSnackBar(SnackBar(content: Text(sent)));
      widget.onChanged(booking);
    } catch (e) {
      if (mounted) setState(() => _error = _isRefusal(e) ? 'hotelErrSlip' : 'hotelDown');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final r = widget.reservation;
    final qr = _qr;
    return HotelPanel(
      title: l10n.tr(r.isDepositDue ? 'hotelPayDepositTitle' : 'hotelPayBalanceTitle'),
      children: [
        if (r.hasPendingSlip)
          HotelAlert(l10n.tr('hotelSlipWaiting'))
        else ...[
          Text(
            formatBaht(r.amountDue),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          if (r.isDepositDue && r.depositDueAt != null)
            Text(
              l10n.fill('hotelPayBefore', {
                'time': formatMoment(r.depositDueAt!, l10n.languageCode),
              }),
              style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w700),
            ),
          const SizedBox(height: 12),
          if (qr != null) ..._transfer(l10n, qr, r.balanceDue),
          if (_error != null) HotelAlert(l10n.tr(_error!), isError: true),
          if (qr == null)
            FilledButton(
              onPressed: _loadQr,
              child: Text(l10n.tr(_error == null ? 'hotelShowQr' : 'hotelRetry')),
            ),
        ],
      ],
    );
  }

  List<Widget> _transfer(AppLocalizations l10n, HotelPromptPayQr qr, double max) {
    final small = Theme.of(context).textTheme.bodySmall;
    return [
      Center(
        child: Semantics(
          label: l10n.fill('hotelPayTo', {'id': qr.promptPayId}),
          child: QrCodeView(data: qr.payload, size: 230, quietZone: 4),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        qr.merchantName,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: Text(l10n.fill('hotelPayTo', {'id': qr.promptPayId}))),
          IconButton(
            tooltip: l10n.tr('hotelCopyId'),
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: qr.promptPayId));
              messenger.showSnackBar(SnackBar(content: Text(l10n.tr('hotelCopied'))));
            },
          ),
        ],
      ),
      Text(l10n.tr('hotelPayScan'), textAlign: TextAlign.center, style: small),
      const SizedBox(height: 4),
      Text(l10n.tr('hotelPayPhone'), textAlign: TextAlign.center, style: small),
      const SizedBox(height: 16),
      Form(
        key: _formKey,
        child: TextFormField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l10n.tr('hotelSlipAmount')),
          validator: (v) {
            final amount = double.tryParse(v?.trim() ?? '');
            return amount != null && amount >= 1 && amount <= max
                ? null
                : l10n.fill('hotelAmountInvalid', {'max': formatBaht(max)});
          },
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : _pickSlip,
        icon: Icon(_slip == null ? Icons.add_photo_alternate_outlined : Icons.check, size: 18),
        label: Text(
          _slip == null ? l10n.tr('hotelChooseSlip') : _slipName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      if (_slip != null) ...[
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: Image.memory(
            _slip!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ],
      const SizedBox(height: 10),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: AppTheme.teal),
        onPressed: _slip == null || _busy ? null : _send,
        child: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(l10n.tr('hotelSlipSend')),
      ),
    ];
  }
}

class _CancelPanel extends ConsumerStatefulWidget {
  final String bookingId;
  final HotelReservation reservation;
  final ValueChanged<HotelBooking> onChanged;

  const _CancelPanel({
    required this.bookingId,
    required this.reservation,
    required this.onChanged,
  });

  @override
  ConsumerState<_CancelPanel> createState() => _CancelPanelState();
}

class _CancelPanelState extends ConsumerState<_CancelPanel> {
  final _formKey = GlobalKey<FormState>();
  final _payoutCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  HotelCancellationQuote? _quote;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _payoutCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final quote =
          await ref.read(hotelRepositoryProvider).getCancellationQuote(widget.bookingId);
      if (!mounted) return;
      setState(() {
        _quote = quote.cancellable ? quote : null;
        _error = quote.cancellable ? null : 'hotelNotCancellable';
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'hotelDown');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm(HotelCancellationQuote quote) async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final done = AppLocalizations.of(context).tr('hotelCancelled');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final booking = await ref.read(hotelRepositoryProvider).cancel(
            widget.bookingId,
            expectedRefund: quote.refund,
            reason: _reasonCtrl.text,
            payoutDetails: _payoutCtrl.text,
          );
      messenger.showSnackBar(SnackBar(content: Text(done)));
      widget.onChanged(booking);
    } catch (e) {
      if (!mounted) return;
      if (e is ApiException && e.statusCode == 409) {
        await _ask();
        if (mounted && _quote != null) setState(() => _error = 'hotelErrRefundChanged');
      } else {
        setState(() => _error = _isRefusal(e) ? 'hotelErrGeneric' : 'hotelDown');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final r = widget.reservation;
    final quote = _quote;
    // Once the free days have passed, the fee is shown when asking to cancel
    final freeUntil = r.lateCancelFeePercent > 0 ? r.freeCancelUntil ?? '' : '';
    final error = _error == null ? null : HotelAlert(l10n.tr(_error!), isError: true);

    if (quote == null) {
      return HotelPanel(
        children: [
          if (freeUntil.compareTo(todayAtHotel()) >= 0) ...[
            Text(
              l10n.fill('hotelFreeCancelUntil', {
                'day': formatDay(freeUntil, l10n.languageCode),
              }),
            ),
            const SizedBox(height: 10),
          ],
          if (error != null) error,
          OutlinedButton(
            onPressed: _busy ? null : _ask,
            child: Text(l10n.tr('hotelCancelBooking')),
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: HotelPanel(
        title: l10n.tr('hotelCancelTitle'),
        children: [
          Text(
            quote.fee > 0
                ? l10n.fill('hotelCancelFee', {'fee': formatBaht(quote.fee)})
                : l10n.tr('hotelCancelFree'),
          ),
          if (quote.refund > 0)
            Text(
              l10n.fill('hotelCancelRefund', {'refund': formatBaht(quote.refund)}),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          if (quote.pendingSlips > 0) HotelAlert(l10n.tr('hotelCancelPendingSlip')),
          const SizedBox(height: 14),
          if (quote.refund > 0) ...[
            TextFormField(
              controller: _payoutCtrl,
              maxLength: 200,
              decoration:
                  InputDecoration(labelText: l10n.tr('hotelCancelPayout'), counterText: ''),
              validator: (v) => (v?.trim() ?? '').isEmpty ? l10n.tr('hotelRequired') : null,
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _reasonCtrl,
            maxLength: 250,
            decoration: InputDecoration(labelText: l10n.tr('hotelCancelReason'), counterText: ''),
          ),
          if (error != null) error,
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.statusSold),
            onPressed: _busy ? null : () => _confirm(quote),
            child: Text(l10n.tr('hotelCancelConfirm')),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _busy ? null : () => setState(() => _quote = null),
            child: Text(l10n.tr('hotelCancelKeep')),
          ),
        ],
      ),
    );
  }
}
