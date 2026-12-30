import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../models/inquiry_model.dart';
import '../../models/property_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  void _showStatusDialog(BuildContext context, WidgetRef ref, PropertyModel prop) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final status in [1, 2, 3, 4])
            ListTile(
              title: Text(l10n.statusLabel(status)),
              trailing: prop.status == status ? const Icon(Icons.check) : null,
              onTap: () async {
                Navigator.pop(ctx);
                await ref.read(myListingsProvider.notifier).updateStatus(prop.id, status);
              },
            ),
        ],
      ),
    );
  }

  void _showInquiries(BuildContext context, WidgetRef ref, PropertyModel prop) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => FutureBuilder<List<InquiryModel>>(
        future: ref.read(inquiryRepositoryProvider).listForProperty(prop.id),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return SizedBox(
              height: 180,
              child: Center(child: Text(l10n.tr('noInquiries'))),
            );
          }
          return SizedBox(
            height: 360,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, i) {
                final inq = items[i];
                return ListTile(
                  title: Text(inq.name),
                  subtitle: Text('${inq.email} • ${inq.phone}\n${inq.message}'),
                  isThreeLine: true,
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, PropertyModel prop) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('delete')),
        content: Text('${l10n.tr('deleteConfirm')}\n\n${prop.name}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.tr('confirm'))),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(myListingsProvider.notifier).deleteListing(prop.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tr('myListings'))),
        body: Center(
          child: FilledButton(
            onPressed: () => context.push('/signin'),
            child: Text(l10n.tr('signIn')),
          ),
        ),
      );
    }

    final listings = ref.watch(myListingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('myListings'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/listing-form'),
        icon: const Icon(Icons.add),
        label: Text(l10n.tr('addListing')),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(myListingsProvider.notifier).refresh(),
        child: listings.when(
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(child: Text(l10n.tr('noListings'))),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final prop = items[i];
                return PropertyCard(
                  property: prop,
                  currency: settings.currency,
                  rates: rates,
                  onTap: () => context.push('/property/${prop.slug}'),
                  footer: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.sync, size: 16),
                        label: Text(l10n.tr('updateStatus')),
                        onPressed: () => _showStatusDialog(context, ref, prop),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: Text(l10n.tr('edit')),
                        onPressed: () => context.push('/listing-form', extra: prop),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.mail_outline, size: 16),
                        label: Text(l10n.tr('inquiries')),
                        onPressed: () => _showInquiries(context, ref, prop),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _confirmDelete(context, ref, prop),
                      ),
                    ],
                  ),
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
