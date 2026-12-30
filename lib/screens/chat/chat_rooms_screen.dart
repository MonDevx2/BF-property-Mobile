import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/chat_models.dart';
import '../../providers/chat_provider.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/settings_provider.dart';

class ChatRoomsScreen extends ConsumerStatefulWidget {
  const ChatRoomsScreen({super.key});

  @override
  ConsumerState<ChatRoomsScreen> createState() => _ChatRoomsScreenState();
}

class _ChatRoomsScreenState extends ConsumerState<ChatRoomsScreen> {
  String _filter = 'all';

  String _formatTime(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('chat')),
        actions: [
          if (roomsAsync.value != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                visualDensity: VisualDensity.compact,
                side: BorderSide.none,
                backgroundColor: roomsAsync.value!.wsConnected
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEF3C7),
                avatar: Icon(
                  Icons.circle,
                  size: 10,
                  color: roomsAsync.value!.wsConnected
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFD97706),
                ),
                label: Text(
                  roomsAsync.value!.wsConnected
                      ? l10n.tr('connected')
                      : l10n.tr('reconnecting'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: roomsAsync.value!.wsConnected
                        ? const Color(0xFF166534)
                        : const Color(0xFF92400E),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                for (final opt in [
                  ('all', l10n.tr('all')),
                  ('buyer', l10n.tr('asBuyer')),
                  ('seller', l10n.tr('asSeller')),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(opt.$2),
                      selected: _filter == opt.$1,
                      onSelected: (_) => setState(() => _filter = opt.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: roomsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(err.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.read(chatRoomsProvider.notifier).refresh(),
                      child: Text(l10n.tr('confirm')),
                    ),
                  ],
                ),
              ),
              data: (payload) {
                final List<ChatRoomSummary> filtered = payload.rooms.where((r) {
                  if (_filter == 'buyer') return r.counterpartRole == 'seller';
                  if (_filter == 'seller') return r.counterpartRole == 'buyer';
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () => ref.read(chatRoomsProvider.notifier).refresh(),
                    child: ListView(
                      children: [
                        const SizedBox(height: 120),
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 56,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            l10n.tr('noChats'),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(chatRoomsProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final room = filtered[idx];
                      final imgUrl = AppConfig.resolveImageUrl(room.propertyImage);
                      final priceText = CurrencyFormatter.format(
                        room.propertyPrice,
                        settings.currency,
                        customRates: rates,
                      );
                      final suffix = room.listingIntent == 'rent' ? '/mo' : '';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: imgUrl.isNotEmpty
                                  ? Image.network(
                                      imgUrl,
                                      width: 54,
                                      height: 54,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => _FallbackThumb(),
                                    )
                                  : _FallbackThumb(),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 13,
                                height: 13,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: room.counterpartOnline
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF94A3B8),
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.surface,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                room.counterpartName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatTime(room.lastMessageAt),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              '${room.propertyName} · $priceText$suffix',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.teal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    room.lastMessagePreview.isEmpty
                                        ? room.counterpartRole.toUpperCase()
                                        : room.lastMessagePreview,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: room.unreadCount > 0
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                if (room.unreadCount > 0)
                                  Container(
                                    margin: const EdgeInsets.only(left: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      room.unreadCount > 99 ? '99+' : '${room.unreadCount}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => context.push('/chat/${room.id}', extra: room),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackThumb extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      color: AppTheme.navy.withValues(alpha: 0.1),
      child: const Icon(Icons.home_outlined, color: AppTheme.navy),
    );
  }
}
