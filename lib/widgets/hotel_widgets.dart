import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/hotel_format.dart';
import '../models/hotel_models.dart';

String hotelRoomName(AppLocalizations l10n, String name, String? nameEn) =>
    l10n.languageCode == 'th' || nameEn == null || nameEn.isEmpty ? name : nameEn;

/// A white card with a heading, the building block of the hotel screens.
class HotelPanel extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const HotelPanel({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Text(title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
              ],
              ...children,
            ],
          ),
        ),
      );
}

/// A label on the left with its value on the right.
class HotelLine extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const HotelLine(this.label, this.value, {super.key, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final style = strong ? const TextStyle(fontWeight: FontWeight.w700) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class HotelAlert extends StatelessWidget {
  final String text;
  final bool isError;

  const HotelAlert(this.text, {super.key, this.isError = false});

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppTheme.statusSold : AppTheme.statusNegotiating;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.3 : 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text, style: TextStyle(color: isDark ? Colors.white : color)),
      ),
    );
  }
}

class HotelBadge extends StatelessWidget {
  final String text;
  final Color color;

  const HotelBadge(this.text, this.color, {super.key});

  /// Where a booking stands, in the guest's words.
  factory HotelBadge.booking(AppLocalizations l10n, HotelBooking booking) {
    final (key, color) = switch (booking.status) {
      'SENDING' => ('hotelStatusSending', AppTheme.statusNegotiating),
      'FAILED' => ('hotelStatusFailed', AppTheme.statusSold),
      'PENDING' => (
          booking.isWaiting ? 'hotelStatusChecking' : 'hotelStatusUnpaid',
          AppTheme.statusNegotiating,
        ),
      'CONFIRMED' => ('hotelStatusConfirmed', AppTheme.statusReady),
      'CHECKED_IN' => ('hotelStatusCheckedIn', AppTheme.statusReady),
      'CHECKED_OUT' => ('hotelStatusCheckedOut', AppTheme.statusPrivate),
      'CANCELLED' => ('hotelStatusCancelled', AppTheme.statusSold),
      'NO_SHOW' => ('hotelStatusNoShow', AppTheme.statusSold),
      _ => (booking.status, AppTheme.statusPrivate),
    };
    return HotelBadge(l10n.tr(key), color);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      );
}

class HotelFact extends StatelessWidget {
  final IconData icon;
  final String text;

  const HotelFact(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ],
      );
}

/// A room type, with its price and button in [children].
class HotelRoomCard extends StatelessWidget {
  final HotelRoomType room;
  final List<Widget> children;

  const HotelRoomCard({super.key, required this.room, required this.children});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final photo = AppConfig.resolveImageUrl(room.photoUrl);
    final noPhoto = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(child: Icon(Icons.bed_outlined, size: 38, color: scheme.onSurfaceVariant)),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 170,
            child: photo.isEmpty
                ? noPhoto
                : Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => noPhoto),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  hotelRoomName(l10n, room.name, room.nameEn),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    HotelFact(
                      Icons.people_outline,
                      l10n.fill('hotelRoomGuests', {
                        'adults': room.maxAdults,
                        'children': room.maxChildren,
                      }),
                    ),
                    HotelFact(Icons.open_in_full, '${room.sizeSqm} m²'),
                    if (room.bedType.isNotEmpty) HotelFact(Icons.bed_outlined, room.bedType),
                  ],
                ),
                if (room.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(room.description),
                ],
                if (room.amenities.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final a in room.amenities)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(a, style: const TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                ],
                const Divider(height: 28),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HotelTermsPanel extends StatelessWidget {
  final HotelTerms terms;

  const HotelTermsPanel(this.terms, {super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lines = [
      terms.depositPercent > 0
          ? l10n.fill('hotelTermDeposit', {
              'percent': formatNumber(terms.depositPercent),
              'hours': terms.holdHours,
            })
          : l10n.tr('hotelTermNoDeposit'),
      terms.lateCancelFeePercent > 0
          ? l10n.fill('hotelTermFreeCancel', {
              'days': terms.freeCancelDays,
              'percent': formatNumber(terms.lateCancelFeePercent),
            })
          : l10n.tr('hotelCancelFree'),
      l10n.fill('hotelTermNoShow', {'percent': formatNumber(terms.noShowFeePercent)}),
    ];
    return HotelPanel(
      title: l10n.tr('hotelTermsTitle'),
      children: [
        for (final line in lines)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $line')),
      ],
    );
  }
}

/// Shown instead of a screen's content when the hotel or the server does not answer.
class HotelUnavailable extends StatelessWidget {
  final VoidCallback onRetry;

  const HotelUnavailable({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.tr('hotelDown'), textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton(onPressed: onRetry, child: Text(l10n.tr('hotelRetry'))),
          ],
        ),
      ),
    );
  }
}
