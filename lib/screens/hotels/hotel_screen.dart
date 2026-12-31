import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/hotel_format.dart';
import '../../models/hotel_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/hotel_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/hotel_widgets.dart';

/// Below this many free rooms the guest is told how many are left.
const _fewRooms = 3;
const _maxGuests = 6;

/// The hotel, a search by dates and guests, and the rooms that are free.
class HotelScreen extends ConsumerStatefulWidget {
  const HotelScreen({super.key});

  @override
  ConsumerState<HotelScreen> createState() => _HotelScreenState();
}

class _HotelScreenState extends ConsumerState<HotelScreen> {
  late HotelStay _form;

  /// The stay that [_offers] is about, which stays the same while the form changes.
  HotelStay? _searched;
  List<HotelOffer>? _offers;
  bool _searching = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final today = todayAtHotel();
    _form = HotelStay(checkIn: addDays(today, 1), checkOut: addDays(today, 2));
  }

  Future<void> _search() async {
    final stay = _form;
    setState(() {
      _searching = true;
      _failed = false;
    });
    try {
      final offers = await ref.read(hotelRepositoryProvider).search(stay);
      if (!mounted) return;
      setState(() {
        _searched = stay;
        _offers = offers;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _pickDay({required bool isCheckIn}) async {
    final first = isCheckIn ? todayAtHotel() : addDays(_form.checkIn, 1);
    DateTime local(String day) => DateUtils.dateOnly(DateTime.parse(day));
    final picked = await showDatePicker(
      context: context,
      initialDate: local(isCheckIn ? _form.checkIn : _form.checkOut),
      firstDate: local(first),
      lastDate: local(addDays(todayAtHotel(), 730)),
    );
    if (picked == null || !mounted) return;
    final day = dayKey(picked);
    setState(() {
      if (!isCheckIn) {
        _form = _form.copyWith(checkOut: day);
      } else {
        _form = _form.copyWith(
          checkIn: day,
          checkOut: _form.checkOut.compareTo(day) > 0 ? null : addDays(day, 1),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final info = ref.watch(hotelInfoProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('navHotels'))),
      body: info.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => HotelUnavailable(onRetry: () => ref.invalidate(hotelInfoProvider)),
        data: (hotel) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _HotelHeader(hotel),
            const SizedBox(height: 14),
            _searchPanel(l10n),
            const SizedBox(height: 20),
            ..._rooms(l10n, hotel),
            const SizedBox(height: 6),
            HotelTermsPanel(hotel.terms),
          ],
        ),
      ),
    );
  }

  Widget _searchPanel(AppLocalizations l10n) => HotelPanel(
        children: [
          Row(
            children: [
              Expanded(
                child: _DayField(
                  label: l10n.tr('hotelCheckIn'),
                  day: formatDay(_form.checkIn, l10n.languageCode),
                  onTap: () => _pickDay(isCheckIn: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DayField(
                  label: l10n.tr('hotelCheckOut'),
                  day: formatDay(_form.checkOut, l10n.languageCode),
                  onTap: () => _pickDay(isCheckIn: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _GuestStepper(
            label: l10n.tr('hotelAdults'),
            value: _form.adults,
            min: 1,
            onChanged: (n) => setState(() => _form = _form.copyWith(adults: n)),
          ),
          _GuestStepper(
            label: l10n.tr('hotelChildren'),
            value: _form.children,
            min: 0,
            onChanged: (n) => setState(() => _form = _form.copyWith(children: n)),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _searching ? null : _search,
            icon: _searching
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search, size: 18),
            label: Text(l10n.tr('hotelSearchButton')),
          ),
          if (_failed) HotelAlert(l10n.tr('hotelDown'), isError: true),
        ],
      );

  List<Widget> _rooms(AppLocalizations l10n, HotelInfo hotel) {
    final stay = _searched;
    final offers = _offers;
    final cards = <Widget>[];
    if (stay == null || offers == null) {
      for (final room in hotel.roomTypes) {
        cards.add(HotelRoomCard(
          room: room,
          children: [
            _Price(room.basePrice),
            Text(l10n.tr('hotelPerNight'), style: Theme.of(context).textTheme.bodySmall),
          ],
        ));
      }
    } else {
      for (final offer in offers) {
        cards.add(_offerCard(l10n, offer, stay));
      }
    }
    return [
      Text(
        stay == null
            ? l10n.tr('hotelRoomsTitle')
            : l10n.fill('hotelOffersTitle', {
                'from': formatDay(stay.checkIn, l10n.languageCode),
                'to': formatDay(stay.checkOut, l10n.languageCode),
              }),
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
      ),
      if (stay == null)
        Text(l10n.tr('hotelRoomsHint'), style: Theme.of(context).textTheme.bodySmall)
      else if (cards.isEmpty)
        HotelAlert(l10n.tr('hotelNoRooms')),
      const SizedBox(height: 12),
      for (final card in cards) ...[card, const SizedBox(height: 14)],
    ];
  }

  Widget _offerCard(AppLocalizations l10n, HotelOffer offer, HotelStay stay) {
    final small = Theme.of(context).textTheme.bodySmall;
    return HotelRoomCard(
      room: offer.roomType,
      children: [
        if (offer.availableRooms <= _fewRooms)
          Text(
            l10n.fill('hotelRoomsLeft', {'n': offer.availableRooms}),
            style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w700),
          ),
        Text(l10n.fill('hotelTotalFor', {'n': offer.nights}), style: small),
        _Price(offer.totalAmount),
        Text(l10n.tr('hotelTaxIncluded'), style: small),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.teal),
          onPressed: () => context.push(
            Uri(
              path: '/hotels/book',
              queryParameters: {'room': '${offer.roomType.id}', ...stay.toQuery()},
            ).toString(),
          ),
          child: Text(l10n.tr('hotelBookRoom')),
        ),
      ],
    );
  }
}

class _HotelHeader extends StatelessWidget {
  final HotelInfo hotel;

  const _HotelHeader(this.hotel);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.fill('hotelTitle', {'name': hotel.name}),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        HotelFact(
          Icons.schedule,
          l10n.fill('hotelTimes', {'in': hotel.checkInTime, 'out': hotel.checkOutTime}),
        ),
        const SizedBox(height: 4),
        HotelFact(Icons.place_outlined, hotel.address),
        Wrap(
          children: [
            TextButton.icon(
              onPressed: () => launchUrl(
                Uri.https('www.google.com', '/maps/search/', {
                  'api': '1',
                  'query': '${hotel.latitude},${hotel.longitude}',
                }),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(l10n.tr('hotelMap')),
            ),
            TextButton.icon(
              onPressed: () => launchUrl(Uri(scheme: 'tel', path: hotel.phone)),
              icon: const Icon(Icons.phone_outlined, size: 18),
              label: Text(l10n.fill('hotelContactPhone', {'phone': hotel.phone})),
            ),
          ],
        ),
      ],
    );
  }
}

class _DayField extends StatelessWidget {
  final String label;
  final String day;
  final VoidCallback onTap;

  const _DayField({required this.label, required this.day, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Text(day, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}

class _GuestStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final ValueChanged<int> onChanged;

  const _GuestStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label)),
          IconButton(
            tooltip: '$label −',
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: '$label +',
            onPressed: value < _maxGuests ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      );
}

/// Baht is what the hotel charges; the reader's own currency is only a guide.
class _Price extends ConsumerWidget {
  final double baht;

  const _Price(this.baht);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(settingsProvider).currency;
    final guide = currency == 'THB'
        ? ''
        : ' ≈ ${CurrencyFormatter.format(baht, currency, customRates: ref.watch(currentRatesMapProvider))}';
    return Text.rich(
      TextSpan(
        text: formatBaht(baht),
        children: [TextSpan(text: guide, style: Theme.of(context).textTheme.bodySmall)],
      ),
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
    );
  }
}
