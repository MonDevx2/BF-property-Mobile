import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../models/search_filter.dart';
import '../../providers/core_providers.dart';
import '../../providers/engagement_providers.dart';
import '../../providers/properties_provider.dart';

class SavedSearchesScreen extends ConsumerWidget {
  const SavedSearchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final searches = ref.watch(savedSearchesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('savedSearches'))),
      body: searches.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(child: Text(l10n.tr('noResults')));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final s = items[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    s.filters.entries
                        .where((e) => e.value != null && e.value.toString().isNotEmpty)
                        .map((e) => '${e.key}: ${e.value}')
                        .join(' • '),
                  ),
                  onTap: () {
                    final f = s.filters;
                    ref.read(searchFilterProvider.notifier).update(
                          SearchFilter(
                            query: f['q']?.toString(),
                            listingIntent: f['listing_intent']?.toString(),
                            province: f['province']?.toString(),
                            propertyType: int.tryParse(f['property_type']?.toString() ?? ''),
                            minPrice: int.tryParse(f['min_price']?.toString() ?? ''),
                            maxPrice: int.tryParse(f['max_price']?.toString() ?? ''),
                            bedrooms: int.tryParse(f['bedrooms']?.toString() ?? ''),
                          ),
                        );
                    context.go('/search');
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      await ref.read(alertsRepositoryProvider).deleteSavedSearch(s.id);
                      ref.invalidate(savedSearchesProvider);
                    },
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
    );
  }
}
