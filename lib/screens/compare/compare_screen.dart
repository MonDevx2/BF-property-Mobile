import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/engagement_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';

class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(compareProvider);
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('compare')),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(compareProvider.notifier).clear(),
              child: Text(l10n.tr('resetFilters')),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.compare_arrows, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  Text(l10n.tr('compareEmpty')),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  columnSpacing: 20,
                  headingRowHeight: 150,
                  columns: [
                    DataColumn(label: Text(l10n.tr('compare'))),
                    for (final p in items)
                      DataColumn(
                        label: SizedBox(
                          width: 150,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: PropertyImage(url: p.firstImage, height: 82, width: 150),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => context.push('/property/${p.slug}'),
                                      child: Text(
                                        p.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () => ref.read(compareProvider.notifier).remove(p.id),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  rows: [
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('price'))),
                      for (final p in items)
                        DataCell(Text(
                          '${CurrencyFormatter.format(p.price, settings.currency, customRates: rates)}${p.isRent ? '/mo' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        )),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('browseType'))),
                      for (final p in items)
                        DataCell(Text('${l10n.propertyTypeLabel(p.propertyType)} (${p.isRent ? l10n.tr('rent') : l10n.tr('sale')})')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('verified'))),
                      for (final p in items) DataCell(Text(p.isVerified ? '✓' : '-')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('size'))),
                      for (final p in items) DataCell(Text('${p.propertySize.toStringAsFixed(0)} ${l10n.sizeUnit(p.propertyType)}')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('bedrooms'))),
                      for (final p in items) DataCell(Text('${p.bedrooms}')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('bathrooms'))),
                      for (final p in items) DataCell(Text('${p.bathrooms}')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('parking'))),
                      for (final p in items) DataCell(Text('${p.parkingSpaces}')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('floors'))),
                      for (final p in items) DataCell(Text('${p.floors}')),
                    ]),
                    DataRow(cells: [
                      DataCell(Text(l10n.tr('province'))),
                      for (final p in items) DataCell(Text(p.province)),
                    ]),
                  ],
                ),
              ),
            ),
    );
  }
}
