import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../models/search_filter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;
    final settings = ref.watch(settingsProvider);
    final recommended = ref.watch(recommendedPropertiesProvider);
    final favorites = ref.watch(favoritesProvider).value ?? [];
    final favIds = favorites.map((e) => e.id).toSet();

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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.tr('appName'),
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy),
        ),
        actions: [
          IconButton(
            tooltip: l10n.tr('favorites'),
            icon: Badge(
              isLabelVisible: favIds.isNotEmpty,
              label: Text('${favIds.length}'),
              child: const Icon(Icons.favorite_outline),
            ),
            onPressed: () => context.go('/favorites'),
          ),
          IconButton(
            tooltip: l10n.tr('settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(recommendedPropertiesProvider);
          if (user != null) await ref.read(favoritesProvider.notifier).refresh();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.navy, AppTheme.teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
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
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('onboard1Desc'),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.go('/search'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: Colors.black54),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.tr('searchHint'),
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => openSearchWith(SearchFilter(propertyType: t.type)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        children: [
                          Image.asset(t.asset, width: 150, height: 112, fit: BoxFit.cover),
                          Container(
                            width: 150,
                            height: 112,
                            alignment: Alignment.bottomLeft,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.72),
                                ],
                              ),
                            ),
                            child: Text(
                              t.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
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
                  height: 290,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final prop = items[i];
                      final isFav = favIds.contains(prop.id) || prop.isFavorite;
                      return SizedBox(
                        width: 245,
                        child: PropertyCard(
                          property: prop,
                          compact: true,
                          currency: settings.currency,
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
