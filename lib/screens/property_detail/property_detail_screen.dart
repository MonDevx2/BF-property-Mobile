import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/exchange_rates.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/engagement_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/contact_owner_sheet.dart';
import '../../widgets/loan_calculator_sheet.dart';
import '../../widgets/property_card.dart';

class PropertyDetailScreen extends ConsumerStatefulWidget {
  final String slugOrId;

  const PropertyDetailScreen({super.key, required this.slugOrId});

  @override
  ConsumerState<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  final _pageCtrl = PageController();
  bool _showInside = false;
  int _imgIndex = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(propertyDetailProvider(widget.slugOrId));
    final settings = ref.watch(settingsProvider);
    final fx = ref.watch(exchangeRatesProvider).value ?? ExchangeRates.fallback();
    final rates = fx.rates;
    final user = ref.watch(authProvider).value;
    final favIds = (ref.watch(favoritesProvider).value ?? []).map((e) => e.id).toSet();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('appName'))),
      body: detail.when(
        data: (prop) {
          final outside = prop.outsideImages.isNotEmpty
              ? prop.outsideImages.map((e) => e.original).toList()
              : [if (prop.firstImage != null) prop.firstImage!];
          final inside = prop.insideImages.isNotEmpty
              ? prop.insideImages.map((e) => e.original).toList()
              : outside;
          final images = _showInside ? inside : outside;
          final isFav = favIds.contains(prop.id) || prop.isFavorite;

          return ListView(
            padding: const EdgeInsets.only(bottom: 110),
            children: [
              SizedBox(
                height: 260,
                child: Stack(
                  children: [
                    PageView.builder(
                      controller: _pageCtrl,
                      itemCount: images.isEmpty ? 1 : images.length,
                      onPageChanged: (i) => setState(() => _imgIndex = i),
                      itemBuilder: (_, i) => PropertyImage(
                        url: images.isEmpty ? null : images[i],
                        height: 260,
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(l10n.tr('outsidePhotos')),
                            selected: !_showInside,
                            onSelected: (_) {
                              setState(() {
                                _showInside = false;
                                _imgIndex = 0;
                              });
                              if (_pageCtrl.hasClients) _pageCtrl.jumpToPage(0);
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(l10n.tr('insidePhotos')),
                            selected: _showInside,
                            onSelected: (_) {
                              setState(() {
                                _showInside = true;
                                _imgIndex = 0;
                              });
                              if (_pageCtrl.hasClients) _pageCtrl.jumpToPage(0);
                            },
                          ),
                        ],
                      ),
                    ),
                    if (images.length > 1)
                      Positioned(
                        bottom: 14,
                        right: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_imgIndex + 1}/${images.length}',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Chip(
                          label: Text(
                            prop.isRent ? l10n.tr('rent') : l10n.statusLabel(prop.status),
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                          backgroundColor: prop.isRent ? AppTheme.teal : statusColorFor(prop.status),
                        ),
                        Chip(label: Text(l10n.propertyTypeLabel(prop.propertyType))),
                        if (prop.isVerified)
                          Chip(
                            label: Text('✓ ${l10n.tr('verified')}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                            backgroundColor: const Color(0xFF059669),
                          ),
                        if (prop.hasPriceDrop)
                          Chip(
                            label: Text(l10n.tr('priceDrop'), style: const TextStyle(color: Colors.white, fontSize: 12)),
                            backgroundColor: const Color(0xFFDC2626),
                          ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: l10n.tr('compare'),
                          icon: const Icon(Icons.compare_arrows),
                          onPressed: () {
                            ref.read(compareProvider.notifier).toggle(prop);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${l10n.tr('compare')}: ${ref.read(compareProvider).length}/3')),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: l10n.tr('reportListing'),
                          icon: const Icon(Icons.flag_outlined),
                          onPressed: () async {
                            final reason = await showModalBottomSheet<String>(
                              context: context,
                              builder: (ctx) => Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final r in ['wrong_price', 'sold_already', 'fraud', 'spam', 'other'])
                                    ListTile(
                                      title: Text(r),
                                      onTap: () => Navigator.pop(ctx, r),
                                    ),
                                ],
                              ),
                            );
                            if (reason == null) return;
                            await ref.read(propertyRepositoryProvider).reportProperty(propertyId: prop.id, reason: reason);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.tr('reportSent'))));
                            }
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? Colors.pink : null,
                          ),
                          onPressed: () async {
                            if (user == null) {
                              context.push('/signin');
                              return;
                            }
                            await ref.read(favoritesProvider.notifier).toggle(prop);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.share_outlined),
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(
                              text:
                                  '${prop.name} - ${CurrencyFormatter.format(prop.price, settings.currency, customRates: rates)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      prop.name,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [prop.address, prop.subDistrict, prop.district, prop.province, prop.zipCode]
                          .where((s) => s.isNotEmpty)
                          .join(', '),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${CurrencyFormatter.format(prop.price, settings.currency, customRates: rates)}${prop.isRent ? '/mo' : ''}',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (prop.isRent && (prop.rentDeposit != null || prop.minLeaseMonths != null)) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (prop.rentDeposit != null)
                            '${l10n.tr('rentDeposit')}: ${CurrencyFormatter.format(prop.rentDeposit!, settings.currency, customRates: rates)}',
                          if (prop.minLeaseMonths != null)
                            '${l10n.tr('minLeaseMonths')}: ${prop.minLeaseMonths}',
                        ].join(' • '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (settings.currency != 'THB') ...[
                      const SizedBox(height: 4),
                      Text(
                        '≈ ${CurrencyFormatter.format(prop.price, 'THB')} · ${fx.rateLine(settings.currency)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.teal,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _DetailTile(Icons.bed_outlined, l10n.tr('bedrooms'), '${prop.bedrooms}'),
                        _DetailTile(Icons.bathtub_outlined, l10n.tr('bathrooms'), '${prop.bathrooms}'),
                        _DetailTile(Icons.directions_car_outlined, l10n.tr('parking'), '${prop.parkingSpaces}'),
                        _DetailTile(Icons.layers_outlined, l10n.tr('floors'), '${prop.floors}'),
                        _DetailTile(
                          Icons.square_foot,
                          l10n.tr('size'),
                          '${prop.propertySize.toStringAsFixed(0)} ${l10n.sizeUnit(prop.propertyType)}',
                        ),
                        if (prop.yearBuilt != null)
                          _DetailTile(Icons.calendar_today, l10n.tr('yearBuilt'), '${prop.yearBuilt}'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.tr('description'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(prop.detail.isEmpty ? '-' : prop.detail),
                    if (prop.furniture.isNotEmpty || prop.centralServices.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        l10n.tr('amenities'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...prop.furniture.map((f) => Chip(label: Text(f))),
                          ...prop.centralServices.map((c) => Chip(label: Text(c))),
                        ],
                      ),
                    ],
                    if (prop.nearbyPlaces.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        l10n.tr('nearbyPlaces'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ...prop.nearbyPlaces.map(
                        (n) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(Icons.place_outlined),
                          title: Text(n.name),
                          trailing: Text('${(n.distanceMeters / 1000).toStringAsFixed(2)} km'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.tr('location'),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(l10n.tr('openMaps')),
                          onPressed: () => launchUrl(
                            Uri.parse('https://www.google.com/maps/search/?api=1&query=${prop.latitude},${prop.longitude}'),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ],
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 220,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(prop.latitude, prop.longitude),
                            initialZoom: 14,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.housetoyou.bfproperty',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(prop.latitude, prop.longitude),
                                  width: 36,
                                  height: 36,
                                  child: const Icon(Icons.location_pin, color: AppTheme.navy, size: 36),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
      ),
      bottomNavigationBar: detail.value == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton.outlined(
                      tooltip: l10n.tr('loanCalculator'),
                      icon: const Icon(Icons.calculate_outlined),
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => LoanCalculatorSheet(
                          initialPrice: detail.value!.price.toDouble(),
                          currency: settings.currency,
                          rates: rates,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.mail_outline, size: 18),
                        label: Text(
                          l10n.tr('contactOwner'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => ContactOwnerSheet(propertyId: detail.value!.id),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: Text(
                          ref.watch(authProvider).value?.id == detail.value!.ownerId
                              ? l10n.tr('chat')
                              : l10n.tr('chatWithSeller'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () async {
                          final currentUser = ref.read(authProvider).value;
                          final prop = detail.value!;
                          if (currentUser == null) {
                            context.push('/signin');
                            return;
                          }
                          if (currentUser.id == prop.ownerId) {
                            context.push('/chat');
                            return;
                          }
                          try {
                            final room = await ref
                                .read(chatRepositoryProvider)
                                .openOrCreateRoom(prop.id);
                            ref.read(chatRoomsProvider.notifier).upsertRoomAndResetUnread(room);
                            if (context.mounted) {
                              context.push('/chat/${room.id}', extra: room);
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.tr('chatStartError'))),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailTile(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
