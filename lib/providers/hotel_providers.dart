import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/hotel_models.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

/// Whether to show the hotel at all. Without an answer from the server it stays hidden.
final hotelsEnabledProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(hotelRepositoryProvider).isEnabled();
  } catch (_) {
    return false;
  }
});

final hotelInfoProvider = FutureProvider.autoDispose<HotelInfo>(
  (ref) => ref.watch(hotelRepositoryProvider).getHotel(),
  retry: (_, __) => null,
);

final hotelBookingsProvider = FutureProvider.autoDispose<List<HotelBooking>>(
  (ref) async {
    if (ref.watch(authProvider).value == null) return const [];
    return ref.watch(hotelRepositoryProvider).listBookings();
  },
  retry: (_, __) => null,
);
