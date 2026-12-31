import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/social_share.dart';
import '../../models/property_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/engagement_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/properties_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';
import '../../widgets/review_status_notice.dart';
import '../../widgets/social_share_sheet.dart';
import '../../widgets/still_available_question.dart';

class MyListingsScreen extends ConsumerStatefulWidget {
  const MyListingsScreen({super.key});

  @override
  ConsumerState<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends ConsumerState<MyListingsScreen> {
  final _searchCtrl = TextEditingController();
  int? _statusFilter;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showStatusDialog(PropertyModel prop) {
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

  Future<void> _answer(PropertyModel prop, {required bool available}) async {
    final messenger = ScaffoldMessenger.of(context);
    final thanks = AppLocalizations.of(context).tr('stillAvailableThanks');
    final listings = ref.read(myListingsProvider.notifier);
    try {
      await (available ? listings.confirmAvailable(prop.id) : listings.updateStatus(prop.id, 3));
      if (available) messenger.showSnackBar(SnackBar(content: Text(thanks)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _confirmDelete(PropertyModel prop) async {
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
      ref.invalidate(ownerAnalyticsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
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
    final analytics = ref.watch(ownerAnalyticsProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('myListings')),
        actions: [
          IconButton(
            tooltip: l10n.tr('inquiries'),
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => context.push('/inquiries'),
          ),
          IconButton(
            tooltip: l10n.tr('agentCrm'),
            icon: const Icon(Icons.work_outline),
            onPressed: () => context.push('/crm'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/listing-form'),
        icon: const Icon(Icons.add),
        label: Text(l10n.tr('addListing')),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(myListingsProvider.notifier).refresh();
          ref.invalidate(ownerAnalyticsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            if (analytics != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    _KpiChip(label: l10n.tr('totalViews'), val: '${analytics.totalViews}'),
                    const SizedBox(width: 8),
                    _KpiChip(label: l10n.tr('favorites'), val: '${analytics.totalFavorites}'),
                    const SizedBox(width: 8),
                    _KpiChip(label: l10n.tr('inquiries'), val: '${analytics.totalInquiries}'),
                    const SizedBox(width: 8),
                    _KpiChip(label: l10n.tr('pendingViewings'), val: '${analytics.pendingAppointments}'),
                  ],
                ),
              ),
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: l10n.tr('searchHint'),
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: Text(l10n.tr('allStatuses')),
                    selected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                  const SizedBox(width: 6),
                  for (final st in [1, 2, 3, 4]) ...[
                    FilterChip(
                      label: Text(l10n.statusLabel(st)),
                      selected: _statusFilter == st,
                      onSelected: (_) => setState(() => _statusFilter = st),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            listings.when(
              data: (items) {
                final q = _searchCtrl.text.trim().toLowerCase();
                final filtered = items.where((p) {
                  if (_statusFilter != null && p.status != _statusFilter) return false;
                  if (q.isNotEmpty && !p.name.toLowerCase().contains(q)) return false;
                  return true;
                }).toList();
                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 80),
                    child: Center(child: Text(l10n.tr('noListings'))),
                  );
                }
                return Column(
                  children: [
                    for (final prop in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PropertyCard(
                          property: prop,
                          currency: settings.currency,
                          rates: rates,
                          onTap: () => context.push('/property/${prop.slug}'),
                          footer: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ReviewStatusNotice(property: prop),
                              if (prop.askedAt != null)
                                StillAvailableQuestion(
                                  property: prop,
                                  onYes: () => _answer(prop, available: true),
                                  onNo: () => _answer(prop, available: false),
                                ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.sync, size: 16),
                                    label: Text(l10n.tr('updateStatus')),
                                    onPressed: () => _showStatusDialog(prop),
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.edit_outlined, size: 16),
                                    label: Text(l10n.tr(prop.needsChanges ? 'reviewFixAndResend' : 'edit')),
                                    onPressed: () => context.push('/listing-form', extra: prop),
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.mail_outline, size: 16),
                                    label: Text(l10n.tr('inquiries')),
                                    onPressed: () => context.push('/inquiries'),
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.share_outlined, size: 16),
                                    label: Text(l10n.tr('sharesCount')),
                                    onPressed: () {
                                      final shareUrl = AppConfig.propertyShareUrl(prop.slug);
                                      final priceText = CurrencyFormatter.format(
                                        prop.price,
                                        settings.currency,
                                        customRates: rates,
                                      );
                                      final payload = SocialShareHelper.buildPropertyCaption(
                                        property: prop,
                                        formattedPrice: '$priceText${prop.isRent ? '/mo' : ''}',
                                        url: shareUrl,
                                        langCode: Localizations.localeOf(context).languageCode,
                                      );
                                      showSocialShareSheet(
                                        context,
                                        title: l10n.tr('shareSocial'),
                                        shareTitle: prop.name,
                                        shareUrl: shareUrl,
                                        ogImageUrl: AppConfig.propertyOgImageUrl(prop.slug),
                                        caption: payload.caption,
                                        hashtags: payload.hashtags,
                                        onChannelShared: (channel) {
                                          ref
                                              .read(propertyRepositoryProvider)
                                              .recordShare(prop.id, channel);
                                        },
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _confirmDelete(prop),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Center(child: Text(err.toString())),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  final String label;
  final String val;

  const _KpiChip({required this.label, required this.val});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Text(val, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
