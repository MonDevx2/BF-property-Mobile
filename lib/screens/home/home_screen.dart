import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/exchange_rates.dart';
import '../../models/search_filter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/engagement_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/hotel_providers.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/loan_calculator_sheet.dart';
import '../../widgets/property_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _showCurrencySheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _CurrencySheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);
    final recommended = ref.watch(recommendedPropertiesProvider);
    final favorites = ref.watch(favoritesProvider).value ?? [];
    final favIds = favorites.map((e) => e.id).toSet();
    final recentItems = ref.watch(recentlyViewedProvider);
    final bankRates = ref.watch(bankRatesProvider).value ?? const [];

    void openSearchWith(SearchFilter filter) {
      ref.read(searchFilterProvider.notifier).update(filter);
      context.go('/search');
    }

    final types = [
      (type: 1, title: l10n.tr('singleHouse'), asset: 'assets/images/type-house-img1.jpg'),
      (type: 2, title: l10n.tr('townhouse'), asset: 'assets/images/type-house-img2.jpg'),
      (type: 3, title: l10n.tr('condo'), asset: 'assets/images/type-condo.jpg'),
    ];

    const provinces = [
      'กรุงเทพมหานคร',
      'เชียงใหม่',
      'ชลบุรี',
      'ระยอง',
      'เชียงราย',
      'ภูเก็ต',
    ];

    final currSym = CurrencyFormatter.symbols[settings.currency] ?? '฿';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pillFill = isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final pillBorder = isDark ? const Color(0xFF2D3E5E) : const Color(0xFFE2E8F0);
    final iconColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final chatUnread = ref.watch(chatRoomsProvider).value?.totalUnread ?? 0;
    final notifUnread = ref.watch(notificationsProvider).value?.unreadCount ?? 0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 14,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE8EDF5),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.navy, AppTheme.teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navy.withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.apartment, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                l10n.tr('appName'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: isDark ? Colors.white : AppTheme.navy,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Material(
            color: pillFill,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showCurrencySheet(context, ref),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pillBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.currency_exchange, size: 14, color: AppTheme.teal),
                    const SizedBox(width: 4),
                    Text(
                      '$currSym ${settings.currency}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: iconColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _AppBarIconPill(
            tooltip: l10n.tr('chat'),
            fill: pillFill,
            border: pillBorder,
            badgeCount: chatUnread,
            icon: Icon(Icons.chat_bubble_outline_rounded, size: 18, color: iconColor),
            onTap: () => context.push(user == null ? '/signin' : '/chat'),
          ),
          const SizedBox(width: 6),
          _AppBarIconPill(
            tooltip: l10n.tr('notifications'),
            fill: pillFill,
            border: pillBorder,
            badgeCount: notifUnread,
            icon: Icon(Icons.notifications_outlined, size: 19, color: iconColor),
            onTap: () => context.push(user == null ? '/signin' : '/notifications'),
          ),
          const SizedBox(width: 6),
          _AppBarIconPill(
            tooltip: l10n.tr('settings'),
            fill: pillFill,
            border: pillBorder,
            badgeCount: 0,
            icon: Icon(Icons.settings_outlined, size: 19, color: iconColor),
            onTap: () => context.push('/settings'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(recommendedPropertiesProvider);
          ref.invalidate(hotelsEnabledProvider);
          await ref.read(exchangeRatesProvider.notifier).refresh(force: true);
          if (user != null) await ref.read(favoritesProvider.notifier).refresh();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0A2146), AppTheme.navy, AppTheme.teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navy.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user != null
                        ? '${l10n.tr('welcome')}, ${user.displayName}'
                        : l10n.tr('onboard1Title'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('onboard1Desc'),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13.5),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.go('/search'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: AppTheme.navy),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.tr('searchHint'),
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.navy.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.tune, size: 16, color: AppTheme.navy),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (ref.watch(hotelsEnabledProvider).value ?? false)
                  ActionChip(
                    avatar: const Icon(Icons.hotel_outlined, size: 16, color: AppTheme.teal),
                    label: Text(l10n.tr('navHotels')),
                    onPressed: () => context.push('/hotels'),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.calculate_outlined, size: 16, color: AppTheme.navy),
                  label: Text(l10n.tr('financialSuite')),
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => LoanCalculatorSheet(
                        initialPrice: 4500000,
                        currency: settings.currency,
                        rates: rates,
                        bankRates: bankRates,
                      ),
                    );
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.train_outlined, size: 16, color: AppTheme.teal),
                  label: Text(l10n.tr('transitSearch')),
                  onPressed: () => openSearchWith(const SearchFilter(transitStation: 'BTS_E5', radiusKm: 1.5)),
                ),
                if (user != null)
                  ActionChip(
                    avatar: const Icon(Icons.work_outline, size: 16, color: Color(0xFF7C3AED)),
                    label: Text(l10n.tr('agentCrm')),
                    onPressed: () => context.push('/crm'),
                  ),
              ],
            ),
            if (recentItems.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.tr('recentlyViewed'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: () => ref.read(recentlyViewedProvider.notifier).clear(),
                    child: Text(l10n.tr('clearHistory')),
                  ),
                ],
              ),
              SizedBox(
                height: 102,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recentItems.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final item = recentItems[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push('/property/${item.slug}'),
                      child: Container(
                        width: 220,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            Text(
                              [item.district, item.province].where((s) => s.isNotEmpty).join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(item.price.toDouble(), settings.currency, customRates: rates),
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 22),
            Text(
              l10n.tr('browseType'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: types.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final t = types[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => openSearchWith(SearchFilter(propertyType: t.type)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          Image.asset(t.asset, width: 152, height: 112, fit: BoxFit.cover),
                          Container(
                            width: 152,
                            height: 112,
                            alignment: Alignment.bottomLeft,
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.76),
                                ],
                              ),
                            ),
                            child: Text(
                              t.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            Text(
              l10n.tr('popularProvinces'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: provinces
                  .map(
                    (prov) => ActionChip(
                      label: Text(prov),
                      onPressed: () => openSearchWith(SearchFilter(province: prov)),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.tr('recommended'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () => openSearchWith(const SearchFilter(sort: 'popular')),
                  child: Text(l10n.tr('seeAll')),
                ),
              ],
            ),
            recommended.when(
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: Text(l10n.tr('noResults'))),
                  );
                }
                return SizedBox(
                  height: 288,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final prop = items[i];
                      final isFav = favIds.contains(prop.id) || prop.isFavorite;
                      return SizedBox(
                        width: 248,
                        child: PropertyCard(
                          property: prop,
                          compact: true,
                          currency: settings.currency,
                          rates: rates,
                          isFavorite: isFav,
                          onTap: () => context.push('/property/${prop.slug}'),
                          onFavoriteTap: () async {
                            if (user == null) {
                              context.push('/signin');
                              return;
                            }
                            try {
                              await ref.read(favoritesProvider.notifier).toggle(prop);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            }
                          },
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: Text(err.toString()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencySheet extends ConsumerStatefulWidget {
  const _CurrencySheet();

  @override
  ConsumerState<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends ConsumerState<_CurrencySheet> {
  bool _loading = false;

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      await ref.read(exchangeRatesProvider.notifier).refresh(force: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final fx = ref.watch(exchangeRatesProvider).value ?? ExchangeRates.fallback();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  l10n.tr('currency'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: (fx.isLive ? const Color(0xFF16A34A) : Colors.orange).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    fx.isLive ? l10n.tr('liveRates') : l10n.tr('fxFallback'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: fx.isLive ? const Color(0xFF15803D) : Colors.orange.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'THB', label: Text('฿ THB')),
                  ButtonSegment(value: 'USD', label: Text(r'$ USD')),
                  ButtonSegment(value: 'CNY', label: Text('¥ CNY')),
                ],
                selected: {settings.currency},
                onSelectionChanged: (s) {
                  final next = s.first;
                  ref.read(settingsProvider.notifier).setCurrency(next);
                  if (next != 'THB') _refresh();
                },
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(fx.rateLine('USD'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(fx.rateLine('CNY'), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.tr('fxSource')}: ${fx.source}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _loading ? null : _refresh,
                icon: _loading
                    ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh, size: 18),
                label: Text(l10n.tr('refreshRates')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppBarIconPill extends StatelessWidget {
  final String tooltip;
  final Color fill;
  final Color border;
  final int badgeCount;
  final Widget icon;
  final VoidCallback onTap;

  const _AppBarIconPill({
    required this.tooltip,
    required this.fill,
    required this.border,
    required this.badgeCount,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Badge(
              isLabelVisible: badgeCount > 0,
              label: Text(badgeCount > 9 ? '9+' : '$badgeCount'),
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}
