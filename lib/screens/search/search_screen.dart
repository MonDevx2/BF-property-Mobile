import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/thai_provinces.dart';
import '../../models/growth_models.dart';
import '../../models/property_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/engagement_providers.dart';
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
  final _mapCtrl = MapController();
  bool _mapMode = false;
  double _mapZoom = 6;
  double _radiusKm = 3;
  PropertyModel? _selectedPin;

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

  Future<void> _saveCurrentSearch() async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      context.push('/signin');
      return;
    }
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('saveSearch')),
        content: TextField(controller: nameCtrl, decoration: InputDecoration(hintText: l10n.tr('saveSearch'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.tr('cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: Text(l10n.tr('confirm')),
          ),
        ],
      ),
    );
    if (name == null || name.length < 2) return;
    final filter = ref.read(searchFilterProvider).toQueryParams();
    filter.remove('page');
    filter.remove('limit');
    filter.remove('sort');
    await ref.read(alertsRepositoryProvider).createSavedSearch(name: name, filters: filter);
    ref.invalidate(savedSearchesProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.tr('savedSearches'))));
    }
  }

  void _searchMapArea() {
    final bounds = _mapCtrl.camera.visibleBounds;
    final cur = ref.read(searchFilterProvider);
    ref.read(searchFilterProvider.notifier).update(
          cur.copyWith(clearBounds: true).copyWith(
                minLat: bounds.south,
                maxLat: bounds.north,
                minLng: bounds.west,
                maxLng: bounds.east,
                page: 1,
              ),
        );
  }

  void _searchMapRadius() {
    final center = _mapCtrl.camera.center;
    final cur = ref.read(searchFilterProvider);
    ref.read(searchFilterProvider.notifier).update(
          cur.copyWith(clearBounds: true).copyWith(
                centerLat: center.latitude,
                centerLng: center.longitude,
                radiusKm: _radiusKm,
                page: 1,
              ),
        );
  }

  List<List<PropertyModel>> _clusterProperties(List<PropertyModel> items, double zoom) {
    if (zoom >= 12) {
      return items.map((p) => [p]).toList();
    }
    final cellDeg = zoom <= 6 ? 1.8 : zoom <= 8 ? 0.55 : zoom <= 10 ? 0.14 : 0.04;
    final buckets = <String, List<PropertyModel>>{};
    for (final p in items) {
      final key = '${(p.latitude / cellDeg).floor()}:${(p.longitude / cellDeg).floor()}';
      buckets.putIfAbsent(key, () => []).add(p);
    }
    return buckets.values.toList();
  }

  void _openFilterSheet() {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final stations = ref.read(transitStationsProvider).value ?? const <TransitStation>[];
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
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: '', label: Text(l10n.tr('all'))),
                    ButtonSegment(value: 'sale', label: Text(l10n.tr('sale'))),
                    ButtonSegment(value: 'rent', label: Text(l10n.tr('rent'))),
                  ],
                  selected: {draft.listingIntent ?? ''},
                  onSelectionChanged: (s) => setModalState(() {
                    final val = s.first;
                    draft = draft.copyWith(listingIntent: val.isEmpty ? null : val, clearIntent: val.isEmpty);
                  }),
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
                    ...ThaiProvinces.all.map((p) => DropdownMenuItem(value: p, child: Text(p))),
                  ],
                  onChanged: (v) => setModalState(() {
                    draft = draft.copyWith(province: v, clearProvince: v == null);
                  }),
                ),
                if (stations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: draft.transitStation,
                    decoration: InputDecoration(labelText: l10n.tr('transitSearch')),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l10n.tr('allStations'))),
                      ...stations.map(
                        (s) => DropdownMenuItem(
                          value: s.code,
                          child: Text('${s.localizedName(langCode)} (${s.lineName})'),
                        ),
                      ),
                    ],
                    onChanged: (v) => setModalState(() {
                      draft = draft.copyWith(clearBounds: true).copyWith(
                            transitStation: v,
                            radiusKm: v != null ? (draft.radiusKm ?? 1.5) : null,
                          );
                    }),
                  ),
                  if (draft.transitStation != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [0.5, 1.0, 1.5, 3.0, 5.0]
                          .map(
                            (r) => ChoiceChip(
                              label: Text('$r km'),
                              selected: (draft.radiusKm ?? 1.5) == r,
                              onSelected: (_) => setModalState(() => draft = draft.copyWith(radiusKm: r)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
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
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('furnishedOnly')),
                  value: draft.hasFurniture,
                  onChanged: (v) => setModalState(() => draft = draft.copyWith(hasFurniture: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('verifiedOnly')),
                  value: draft.verifiedOnly,
                  onChanged: (v) => setModalState(() => draft = draft.copyWith(verifiedOnly: v)),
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
    final compareList = ref.watch(compareProvider);
    final compareIds = compareList.map((e) => e.id).toSet();
    final unread = ref.watch(notificationsProvider).value?.unreadCount ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('search')),
        actions: [
          IconButton(
            tooltip: _mapMode ? l10n.tr('listView') : l10n.tr('mapView'),
            icon: Icon(_mapMode ? Icons.view_list_outlined : Icons.map_outlined),
            onPressed: () => setState(() {
              _mapMode = !_mapMode;
              _selectedPin = null;
            }),
          ),
          IconButton(
            tooltip: l10n.tr('saveSearch'),
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: _saveCurrentSearch,
          ),
          IconButton(
            tooltip: l10n.tr('notifications'),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => context.push(user == null ? '/signin' : '/notifications'),
          ),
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
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.tr('searchHint'),
                prefixIcon: const Icon(Icons.search),
                isDense: true,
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
                  label: Text(l10n.tr('sale')),
                  selected: filter.listingIntent == 'sale',
                  onSelected: (sel) => ref.read(searchFilterProvider.notifier).update(
                        filter.copyWith(listingIntent: sel ? 'sale' : null, clearIntent: !sel, page: 1),
                      ),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: Text(l10n.tr('rent')),
                  selected: filter.listingIntent == 'rent',
                  onSelected: (sel) => ref.read(searchFilterProvider.notifier).update(
                        filter.copyWith(listingIntent: sel ? 'rent' : null, clearIntent: !sel, page: 1),
                      ),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: Text(l10n.tr('verified')),
                  selected: filter.verifiedOnly,
                  onSelected: (sel) => ref.read(searchFilterProvider.notifier).update(
                        filter.copyWith(verifiedOnly: sel, page: 1),
                      ),
                ),
                if (filter.hasMapBounds) ...[
                  const SizedBox(width: 6),
                  InputChip(
                    label: Text(l10n.tr('mapView')),
                    onDeleted: () => ref.read(searchFilterProvider.notifier).update(
                          filter.copyWith(clearBounds: true, page: 1),
                        ),
                  ),
                ],
                const SizedBox(width: 6),
                for (final t in [1, 2, 3]) ...[
                  FilterChip(
                    label: Text(l10n.propertyTypeLabel(t)),
                    selected: filter.propertyType == t,
                    onSelected: (sel) => ref.read(searchFilterProvider.notifier).update(
                          filter.copyWith(propertyType: sel ? t : null, clearType: !sel, page: 1),
                        ),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          Expanded(
            child: results.when(
              data: (pageData) {
                if (_mapMode) {
                  final stations = ref.watch(transitStationsProvider).value ?? const <TransitStation>[];
                  TransitStation? activeStation;
                  if (filter.transitStation != null) {
                    for (final s in stations) {
                      if (s.code == filter.transitStation) {
                        activeStation = s;
                        break;
                      }
                    }
                  }
                  final center = activeStation != null
                      ? LatLng(activeStation.latitude, activeStation.longitude)
                      : (filter.centerLat != null && filter.centerLng != null)
                          ? LatLng(filter.centerLat!, filter.centerLng!)
                          : pageData.data.isNotEmpty
                              ? LatLng(pageData.data.first.latitude, pageData.data.first.longitude)
                              : const LatLng(13.7563, 100.5018);
                  final clusters = _clusterProperties(pageData.data, _mapZoom);
                  final circles = <CircleMarker>[];
                  if (activeStation != null) {
                    circles.add(
                      CircleMarker(
                        point: LatLng(activeStation.latitude, activeStation.longitude),
                        radius: (filter.radiusKm ?? 1.5) * 1000,
                        useRadiusInMeter: true,
                        color: Color(activeStation.lineColorValue).withValues(alpha: 0.14),
                        borderColor: Color(activeStation.lineColorValue),
                        borderStrokeWidth: 2,
                      ),
                    );
                  } else if (filter.centerLat != null && filter.centerLng != null) {
                    circles.add(
                      CircleMarker(
                        point: LatLng(filter.centerLat!, filter.centerLng!),
                        radius: (filter.radiusKm ?? 3.0) * 1000,
                        useRadiusInMeter: true,
                        color: AppTheme.navy.withValues(alpha: 0.14),
                        borderColor: AppTheme.navy,
                        borderStrokeWidth: 2,
                      ),
                    );
                  }

                  return Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapCtrl,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: activeStation != null ? 14 : 6,
                          onPositionChanged: (pos, _) {
                            final nextZ = pos.zoom;
                            if ((nextZ - _mapZoom).abs() >= 0.6) {
                              setState(() => _mapZoom = nextZ);
                            }
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.housetoyou.bfproperty',
                          ),
                          if (circles.isNotEmpty) CircleLayer(circles: circles),
                          MarkerLayer(
                            markers: clusters.map((bucket) {
                              final lat = bucket.fold<double>(0, (s, e) => s + e.latitude) / bucket.length;
                              final lng = bucket.fold<double>(0, (s, e) => s + e.longitude) / bucket.length;
                              if (bucket.length > 1) {
                                return Marker(
                                  point: LatLng(lat, lng),
                                  width: 40,
                                  height: 40,
                                  child: GestureDetector(
                                    onTap: () {
                                      _mapCtrl.move(LatLng(lat, lng), (_mapZoom + 3).clamp(6, 15));
                                    },
                                    child: Container(
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: AppTheme.navy,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 3),
                                      ),
                                      child: Text(
                                        '${bucket.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final p = bucket.first;
                              final label = CurrencyFormatter.formatCompact(
                                p.price,
                                settings.currency,
                                customRates: rates,
                              );
                              return Marker(
                                point: LatLng(p.latitude, p.longitude),
                                width: 82,
                                height: 32,
                                child: GestureDetector(
                                  onTap: () => setState(() => _selectedPin = p),
                                  child: Container(
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: p.isRent ? AppTheme.teal : AppTheme.navy,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: Text(
                                      label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 10,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            FilledButton.icon(
                              icon: const Icon(Icons.search, size: 15),
                              label: Text(l10n.tr('searchThisArea')),
                              onPressed: _searchMapArea,
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.radar, size: 15, color: AppTheme.teal),
                              label: Text('${l10n.tr('radiusSearch')} ${_radiusKm.toStringAsFixed(0)} km'),
                              onPressed: _searchMapRadius,
                            ),
                            DropdownButton<double>(
                              value: _radiusKm,
                              dropdownColor: Colors.white,
                              items: const [1.0, 2.0, 3.0, 5.0, 10.0]
                                  .map((r) => DropdownMenuItem(value: r, child: Text('${r.toInt()} km')))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _radiusKm = v);
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_selectedPin != null)
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: PropertyCard(
                            property: _selectedPin!,
                            currency: settings.currency,
                            rates: rates,
                            compact: true,
                            isFavorite: favIds.contains(_selectedPin!.id),
                            isComparing: compareIds.contains(_selectedPin!.id),
                            onTap: () => context.push('/property/${_selectedPin!.slug}'),
                            onCompareTap: () => ref.read(compareProvider.notifier).toggle(_selectedPin!),
                          ),
                        ),
                    ],
                  );
                }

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
                      isComparing: compareIds.contains(prop.id),
                      onTap: () => context.push('/property/${prop.slug}'),
                      onCompareTap: () => ref.read(compareProvider.notifier).toggle(prop),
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
          if (compareList.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Row(
                children: [
                  const Icon(Icons.compare_arrows, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${compareList.length}/3 ${l10n.tr('compare')}')),
                  FilledButton(
                    onPressed: () => context.push('/compare'),
                    child: Text(l10n.tr('compareNow')),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
