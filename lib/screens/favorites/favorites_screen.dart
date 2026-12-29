import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tr('favorites'))),
        body: Center(
          child: FilledButton(
            onPressed: () => context.push('/signin'),
            child: Text(l10n.tr('signIn')),
          ),
        ),
      );
    }

    final favs = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('favorites'))),
      body: RefreshIndicator(
        onRefresh: () => ref.read(favoritesProvider.notifier).refresh(),
        child: favs.when(
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(child: Text(l10n.tr('noFavorites'))),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final prop = items[i];
                return PropertyCard(
                  property: prop,
                  currency: settings.currency,
                  rates: rates,
                  isFavorite: true,
                  onTap: () => context.push('/property/${prop.slug}'),
                  onFavoriteTap: () => ref.read(favoritesProvider.notifier).toggle(prop),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
        ),
      ),
    );
  }
}
