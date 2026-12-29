import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/thai_provinces.dart';
import '../../providers/auth_provider.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = ref.read(searchFilterProvider).query ?? '';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet() {
    final l10n = AppLocalizations.of(context);
    var draft = ref.read(searchFilterProvider);
    final minPriceCtrl = TextEditingController(text: draft.minPrice?.toString() ?? '');
    final maxPriceCtrl = TextEditingController(text: draft.maxPrice?.toString() ?? '');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.tr('filters'),
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: draft.propertyType,
                  decoration: InputDecoration(labelText: l10n.tr('browseType')),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.tr('allTypes'))),
                    DropdownMenuItem(value: 1, child: Text(l10n.tr('singleHouse'))),
                    DropdownMenuItem(value: 2, child: Text(l10n.tr('townhouse'))),
                    DropdownMenuItem(value: 3, child: Text(l10n.tr('condo'))),
                  ],
                  onChanged: (v) => setModalState(() {
                    draft = draft.copyWith(propertyType: v, clearType: v == null);
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: draft.province,
                  decoration: InputDecoration(labelText: l10n.tr('province')),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.tr('allProvinces'))),
                    ...ThaiProvinces.all.map(
                      (p) => DropdownMenuItem(value: p, child: Text(p)),
                    ),
                  ],
                  onChanged: (v) => setModalState(() {
                    draft = draft.copyWith(province: v, clearProvince: v == null);
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: l10n.tr('minPrice')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: maxPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: l10n.tr('maxPrice')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: draft.sort,
                  decoration: InputDecoration(labelText: l10n.tr('sortBy')),
                  items: const [
                    DropdownMenuItem(value: 'newest', child: Text('Newest')),
                    DropdownMenuItem(value: 'popular', child: Text('Popular')),
                    DropdownMenuItem(value: 'price_asc', child: Text('Price ↑')),
                    DropdownMenuItem(value: 'price_desc', child: Text('Price ↓')),
                    DropdownMenuItem(value: 'name_asc', child: Text('Name A-Z')),
                  ],
                  onChanged: (v) => setModalState(() => draft = draft.copyWith(sort: v ?? 'newest')),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('furnishedOnly')),
                  value: draft.hasFurniture,
                  onChanged: (v) => setModalState(() => draft = draft.copyWith(hasFurniture: v)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(searchFilterProvider.notifier).reset();
                          Navigator.pop(ctx);
                        },
                        child: Text(l10n.tr('resetFilters')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          ref.read(searchFilterProvider.notifier).update(
                                draft.copyWith(
                                  query: _searchCtrl.text.trim(),
                                  minPrice: int.tryParse(minPriceCtrl.text.trim()),
                                  maxPrice: int.tryParse(maxPriceCtrl.text.trim()),
                                  page: 1,
                                ),
                              );
                          Navigator.pop(ctx);
                        },
                        child: Text(l10n.tr('applyFilters')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(searchFilterProvider);
    final results = ref.watch(searchResultsProvider);
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);
    final user = ref.watch(authProvider).value;
    final favIds = (ref.watch(favoritesProvider).value ?? []).map((e) => e.id).toSet();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('search')),
        actions: [
          IconButton(
            tooltip: l10n.tr('filters'),
            icon: const Icon(Icons.tune),
            onPressed: _openFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.tr('searchHint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    ref.read(searchFilterProvider.notifier).update(
                          filter.copyWith(query: '', page: 1),
                        );
                  },
                ),
              ),
              onSubmitted: (val) => ref.read(searchFilterProvider.notifier).update(
                    filter.copyWith(query: val.trim(), page: 1),
                  ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  label: Text(l10n.tr('allTypes')),
                  selected: filter.propertyType == null,
                  onSelected: (_) => ref
                      .read(searchFilterProvider.notifier)
                      .update(filter.copyWith(clearType: true, page: 1)),
                ),
                const SizedBox(width: 8),
                for (final t in [1, 2, 3]) ...[
                  FilterChip(
                    label: Text(l10n.propertyTypeLabel(t)),
                    selected: filter.propertyType == t,
                    onSelected: (_) => ref
                        .read(searchFilterProvider.notifier)
                        .update(filter.copyWith(propertyType: t, page: 1)),
                  ),
                  const SizedBox(width: 8),
                ],
                if (filter.province != null)
                  InputChip(
                    label: Text(filter.province!),
                    onDeleted: () => ref
                        .read(searchFilterProvider.notifier)
                        .update(filter.copyWith(clearProvince: true, page: 1)),
                  ),
              ],
            ),
          ),
          if (results.value != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
              child: Row(
                children: [
                  Text(
                    '${results.value!.meta.total} ${l10n.tr('resultsCount')}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Expanded(
            child: results.when(
              data: (pageData) {
                if (pageData.data.isEmpty) {
                  return Center(child: Text(l10n.tr('noResults')));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: pageData.data.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final prop = pageData.data[i];
                    return PropertyCard(
                      property: prop,
                      currency: settings.currency,
                      rates: rates,
                      isFavorite: favIds.contains(prop.id) || prop.isFavorite,
                      onTap: () => context.push('/property/${prop.slug}'),
                      onFavoriteTap: () async {
                        if (user == null) {
                          context.push('/signin');
                          return;
                        }
                        await ref.read(favoritesProvider.notifier).toggle(prop);
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
            ),
          ),
        ],
      ),
    );
  }
}
