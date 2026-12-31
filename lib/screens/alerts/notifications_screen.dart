import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/open_website.dart';
import '../../core/push/alert_link.dart';
import '../../providers/engagement_providers.dart';

/// The server writes these titles in English, so the app says them in the reader's language.
const _hotelTitles = {
  'hotel_booking_received': 'notifHotelReceived',
  'hotel_confirmed': 'notifHotelConfirmed',
  'hotel_cancelled': 'notifHotelCancelled',
  'hotel_slip_rejected': 'notifHotelSlipRejected',
  'hotel_refunded': 'notifHotelRefunded',
  'hotel_booking_failed': 'notifHotelFailed',
};

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final payload = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('notifications')),
        actions: [
          TextButton(
            onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
            child: Text(l10n.tr('markAllRead')),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(notificationsProvider.notifier).refresh(),
        child: payload.when(
          data: (data) {
            if (data.items.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(child: Text(l10n.tr('noInquiries'))),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: data.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = data.items[i];
                final hotelTitle = _hotelTitles[n.kind];
                IconData icon = Icons.notifications_outlined;
                if (hotelTitle != null) icon = Icons.hotel_outlined;
                if (n.kind == 'price_drop') icon = Icons.trending_down;
                if (n.kind == 'saved_search_match') icon = Icons.bookmark_added_outlined;
                if (n.kind == 'property_verified') icon = Icons.verified_outlined;
                if (n.kind == 'listing_check' || n.kind == 'listing_hidden') icon = Icons.home_work_outlined;
                if (n.kind.startsWith('boost_')) icon = Icons.auto_awesome_outlined;
                if (n.kind.startsWith('rental_')) icon = Icons.key_outlined;
                if (n.kind.contains('inquiry') || n.kind.contains('appointment')) {
                  icon = Icons.message_outlined;
                }

                return Card(
                  child: ListTile(
                    leading: Icon(
                      icon,
                      color: n.isRead ? Colors.grey : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      hotelTitle == null ? n.title : l10n.tr(hotelTitle),
                      style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700),
                    ),
                    subtitle: Text(n.body),
                    trailing: n.isRead
                        ? null
                        : const CircleAvatar(radius: 5, backgroundColor: Colors.red),
                    onTap: () async {
                      if (!n.isRead) {
                        await ref.read(notificationsProvider.notifier).markRead(n.id);
                      }
                      if (!context.mounted) return;
                      if (webPathFor(n.link) case final web?) {
                        await openWebsite(web);
                        return;
                      }
                      final path = appPathFor(n.link);
                      if (path == null) return;
                      isTabPath(path) ? context.go(path) : context.push(path);
                    },
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ),
    );
  }
}
