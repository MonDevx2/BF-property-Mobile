import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/hotel_format.dart';
import '../../models/hotel_models.dart';
import '../../providers/hotel_providers.dart';
import '../../widgets/hotel_widgets.dart';

class HotelBookingsScreen extends ConsumerWidget {
  const HotelBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bookings = ref.watch(hotelBookingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('navHotelBookings'))),
      body: bookings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => HotelUnavailable(onRetry: () => ref.invalidate(hotelBookingsProvider)),
        data: (items) => RefreshIndicator(
          onRefresh: () => ref.refresh(hotelBookingsProvider.future),
          child: items.isEmpty
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(32, 100, 32, 32),
                  children: [
                    Text(l10n.tr('hotelNoBookings'), textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => context.push('/hotels'),
                      child: Text(l10n.tr('hotelSearchButton')),
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _BookingCard(items[i]),
                ),
        ),
      ),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  final HotelBooking booking;

  const _BookingCard(this.booking);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lang = l10n.languageCode;
    final r = booking.reservation;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await context.push('/hotel-bookings/${booking.id}');
          ref.invalidate(hotelBookingsProvider);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r == null
                          ? l10n.tr('navHotels')
                          : hotelRoomName(l10n, r.roomTypeName, r.roomTypeNameEn),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatDay(booking.checkInDate, lang)} – ${formatDay(booking.checkOutDate, lang)}',
                    ),
                    if (r != null)
                      Text(
                        '${formatBaht(r.totalAmount)} · ${r.confirmationCode}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 8),
                    HotelBadge.booking(l10n, booking),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
