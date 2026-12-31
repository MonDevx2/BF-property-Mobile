import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/hotel_format.dart';
import '../../core/utils/validators.dart';
import '../../models/hotel_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/hotel_providers.dart';
import '../../widgets/hotel_widgets.dart';

/// Guest details and the price for one room type, up to sending the booking.
class HotelBookScreen extends ConsumerStatefulWidget {
  final int roomTypeId;
  final HotelStay stay;

  const HotelBookScreen({super.key, required this.roomTypeId, required this.stay});

  @override
  ConsumerState<HotelBookScreen> createState() => _HotelBookScreenState();
}

class _HotelBookScreenState extends ConsumerState<HotelBookScreen> {
  /// Belongs to this form, so that sending it again after a lost answer never books twice.
  final String _bookingId = newUuid();
  final _formKey = GlobalKey<FormState>();
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _requestsCtrl = TextEditingController();
  late Future<HotelOffer?> _offer;
  String? _error;
  bool _mustSearch = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).value;
    if (user != null) {
      final names = user.displayName.trim().split(RegExp(r'\s+'));
      _firstCtrl.text = names.first;
      _lastCtrl.text = names.skip(1).join(' ');
      _emailCtrl.text = user.email;
      _phoneCtrl.text = user.phone ?? '';
    }
    _offer = _loadOffer();
  }

  @override
  void dispose() {
    for (final c in [_firstCtrl, _lastCtrl, _emailCtrl, _phoneCtrl, _requestsCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The price may be older than this screen, so it is asked again. Null when the room is gone.
  Future<HotelOffer?> _loadOffer() async {
    final offers = await ref.read(hotelRepositoryProvider).search(widget.stay);
    return offers.where((o) => o.roomType.id == widget.roomTypeId).firstOrNull;
  }

  Future<void> _submit(HotelOffer offer) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final booking = await ref.read(hotelRepositoryProvider).book(
            id: _bookingId,
            offer: offer,
            stay: widget.stay,
            firstName: _firstCtrl.text,
            lastName: _lastCtrl.text,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            specialRequests: _requestsCtrl.text,
          );
      if (!mounted) return;
      ref.invalidate(hotelBookingsProvider);
      // Going back from the booking leads to the rooms, not to a form that is already used
      context.pushReplacement('/hotel-bookings/${booking.id}');
    } on ApiException catch (e) {
      if (!mounted) return;
      final status = e.statusCode;
      setState(() {
        _busy = false;
        _mustSearch = status == 409;
        _error = switch (status) {
          409 => 'hotelErrChanged',
          403 => 'hotelErrTooMany',
          400 || 422 => 'hotelErrDetails',
          0 || >= 500 => 'hotelErrNoAnswer',
          _ => 'hotelErrGeneric',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('hotelBookTitle'))),
      body: FutureBuilder<HotelOffer?>(
        future: _offer,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return HotelUnavailable(onRetry: () => setState(() => _offer = _loadOffer()));
          }
          final offer = snap.data;
          if (offer == null) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HotelAlert(l10n.tr('hotelErrChanged'), isError: true),
                  const SizedBox(height: 10),
                  _searchAgain(l10n),
                ],
              ),
            );
          }
          return _form(l10n, offer);
        },
      ),
    );
  }

  Widget _searchAgain(AppLocalizations l10n) => FilledButton(
        onPressed: () => context.canPop() ? context.pop() : context.go('/hotels'),
        child: Text(l10n.tr('hotelSearchAgain')),
      );

  Widget _form(AppLocalizations l10n, HotelOffer offer) {
    final stay = widget.stay;
    final lang = l10n.languageCode;
    final terms = ref.watch(hotelInfoProvider).value?.terms;
    String? required(String? v) =>
        (v?.trim() ?? '').isEmpty ? l10n.tr('hotelRequired') : null;

    Widget field(
      TextEditingController controller,
      String label, {
      int maxLength = 100,
      int maxLines = 1,
      String? hint,
      TextInputType? type,
      String? autofill,
      String? Function(String?)? validator,
    }) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            controller: controller,
            maxLength: maxLength,
            maxLines: maxLines,
            keyboardType: type,
            autofillHints: autofill == null ? null : [autofill],
            decoration: InputDecoration(labelText: label, hintText: hint, counterText: ''),
            validator: validator,
          ),
        );

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        // Every field stays built, so that all of them are checked together
        cacheExtent: 3000,
        children: [
          HotelPanel(
            title: l10n.tr('hotelYourStay'),
            children: [
              Text(
                hotelRoomName(l10n, offer.roomType.name, offer.roomType.nameEn),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              HotelLine(l10n.tr('hotelCheckIn'), formatDay(stay.checkIn, lang)),
              HotelLine(l10n.tr('hotelCheckOut'), formatDay(stay.checkOut, lang)),
              HotelLine(
                l10n.fill('hotelNights', {'n': offer.nights}),
                l10n.fill('hotelRoomGuests', {'adults': stay.adults, 'children': stay.children}),
              ),
              HotelLine(l10n.tr('hotelMoneyTotal'), formatBaht(offer.totalAmount), strong: true),
              if (offer.depositAmount > 0) ...[
                HotelLine(l10n.tr('hotelPayNow'), formatBaht(offer.depositAmount)),
                HotelLine(
                  l10n.tr('hotelPayLater'),
                  formatBaht(offer.totalAmount - offer.depositAmount),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          HotelPanel(
            children: [
              const SizedBox(height: 4),
              field(
                _firstCtrl,
                l10n.tr('hotelFirstName'),
                autofill: AutofillHints.givenName,
                validator: required,
              ),
              field(
                _lastCtrl,
                l10n.tr('hotelLastName'),
                autofill: AutofillHints.familyName,
                validator: required,
              ),
              field(
                _emailCtrl,
                l10n.tr('email'),
                maxLength: 150,
                type: TextInputType.emailAddress,
                autofill: AutofillHints.email,
                validator: (v) =>
                    Validators.email(v) == null ? null : l10n.tr('hotelEmailInvalid'),
              ),
              field(
                _phoneCtrl,
                l10n.tr('phone'),
                maxLength: 32,
                type: TextInputType.phone,
                autofill: AutofillHints.telephoneNumber,
                validator: (v) =>
                    (v?.trim() ?? '').length < 9 ? l10n.tr('hotelPhoneInvalid') : null,
              ),
              field(
                _requestsCtrl,
                l10n.tr('hotelRequests'),
                hint: l10n.tr('hotelRequestsHint'),
                maxLength: 1000,
                maxLines: 3,
              ),
            ],
          ),
          if (terms != null) ...[const SizedBox(height: 14), HotelTermsPanel(terms)],
          const SizedBox(height: 14),
          if (_error != null) HotelAlert(l10n.tr(_error!), isError: true),
          if (_mustSearch)
            _searchAgain(l10n)
          else
            FilledButton(
              onPressed: _busy ? null : () => _submit(offer),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.tr('hotelConfirmBooking')),
            ),
          const SizedBox(height: 8),
          Text(
            l10n.tr('hotelBookAgree'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
