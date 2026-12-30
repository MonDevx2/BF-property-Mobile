import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/social_share.dart';
import '../../models/growth_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/property_card.dart';
import '../../widgets/social_share_sheet.dart';

final agentProfileProvider =
    FutureProvider.family<AgentProfileResponse, String>((ref, id) {
  return ref.watch(growthRepositoryProvider).getAgentProfile(id);
});

final agentReviewsProvider =
    FutureProvider.family<AgentReviewsResponse, String>((ref, id) {
  return ref.watch(growthRepositoryProvider).listAgentReviews(id);
});

class AgentProfileScreen extends ConsumerWidget {
  final String agentId;

  const AgentProfileScreen({super.key, required this.agentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(agentProfileProvider(agentId));
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);
    final loadedAgent = profileAsync.value?.agent;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('agentProfile')),
        actions: [
          if (loadedAgent != null)
            IconButton(
              tooltip: l10n.tr('shareAgentCert'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () {
                final shareUrl = AppConfig.agentShareUrl(loadedAgent.id);
                final payload = SocialShareHelper.buildAgentCaption(
                  agent: loadedAgent,
                  url: shareUrl,
                  langCode: Localizations.localeOf(context).languageCode,
                );
                showSocialShareSheet(
                  context,
                  title: l10n.tr('shareAgentCert'),
                  shareTitle: '${loadedAgent.displayName} | BF-property',
                  shareUrl: shareUrl,
                  ogImageUrl: AppConfig.agentOgImageUrl(loadedAgent.id),
                  caption: payload.caption,
                  hashtags: payload.hashtags,
                );
              },
            ),
        ],
      ),
      body: profileAsync.when(
        data: (profile) {
          final agent = profile.agent;
          final stats = profile.stats;
          final avatarUrl = AppConfig.resolveImageUrl(agent.photoUrl);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: AppTheme.navy.withValues(alpha: 0.12),
                        backgroundImage:
                            avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                        child: avatarUrl.isEmpty
                            ? Text(
                                agent.displayName.isNotEmpty
                                    ? agent.displayName[0].toUpperCase()
                                    : 'A',
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.navy,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  agent.displayName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                if (agent.isVerifiedAgent)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF059669),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '✓ ${l10n.tr('verifiedAgent')}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                if (agent.reviewCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '★ ${agent.avgRating.toStringAsFixed(1)} (${agent.reviewCount})',
                                      style: const TextStyle(
                                        color: Color(0xFF92400E),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (agent.agencyName != null &&
                                agent.agencyName!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                agent.agencyName!,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.navy,
                                    ),
                              ),
                            ],
                            if (agent.licenseNo != null &&
                                agent.licenseNo!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                '${l10n.tr('licenseNo')}: ${agent.licenseNo}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            if (agent.bio.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(agent.bio),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: l10n.tr('myListings'),
                      value: '${stats.totalListings}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatCard(
                      label: l10n.tr('featured'),
                      value: '${stats.featuredListings}',
                      valueColor: const Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatCard(
                      label: l10n.tr('responseRate'),
                      value: '${agent.responseRate}%',
                      valueColor: AppTheme.teal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                '${l10n.tr('myListings')} (${profile.properties.length})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ...profile.properties.map(
                (prop) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PropertyCard(
                    property: prop,
                    currency: settings.currency,
                    rates: rates,
                    onTap: () => context.push('/property/${prop.slug}'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _AgentReviewsSection(agentId: agentId),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
      ),
    );
  }
}

class _AgentReviewsSection extends ConsumerStatefulWidget {
  final String agentId;
  const _AgentReviewsSection({required this.agentId});

  @override
  ConsumerState<_AgentReviewsSection> createState() => _AgentReviewsSectionState();
}

class _AgentReviewsSectionState extends ConsumerState<_AgentReviewsSection> {
  final _commentCtrl = TextEditingController();
  int _rating = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reviewsAsync = ref.watch(agentReviewsProvider(widget.agentId));

    return reviewsAsync.when(
      data: (data) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${l10n.tr('agentReviews')} (${data.reviewCount})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    data.reviewCount > 0 ? '★ ${data.avgRating.toStringAsFixed(1)}' : '—',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFD97706)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (data.canReview) ...[
                Text(l10n.tr('writeReview'), style: const TextStyle(fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        icon: Icon(
                          i <= _rating ? Icons.star : Icons.star_border,
                          color: const Color(0xFFF59E0B),
                        ),
                        onPressed: () => setState(() => _rating = i),
                      ),
                  ],
                ),
                TextField(
                  controller: _commentCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(hintText: l10n.tr('reviewCommentHint')),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _submitting
                      ? null
                      : () async {
                          setState(() => _submitting = true);
                          try {
                            await ref.read(growthRepositoryProvider).upsertAgentReview(
                                  widget.agentId,
                                  rating: _rating,
                                  comment: _commentCtrl.text.trim(),
                                );
                            _commentCtrl.clear();
                            ref.invalidate(agentReviewsProvider(widget.agentId));
                            ref.invalidate(agentProfileProvider(widget.agentId));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.tr('reviewSaved'))),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _submitting = false);
                          }
                        },
                  child: Text(l10n.tr('submitReview')),
                ),
                const Divider(height: 22),
              ] else ...[
                Text(
                  l10n.tr('reviewLocked'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
              ],
              if (data.items.isEmpty)
                Text(l10n.tr('noReviewsYet'), style: Theme.of(context).textTheme.bodySmall)
              else
                for (final rev in data.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(rev.reviewerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('★ ${rev.rating}', style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w700)),
                          ],
                        ),
                        if (rev.isVerifiedInteraction)
                          Text(
                            '✓ ${l10n.tr('verifiedInteraction')}',
                            style: const TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        if (rev.comment.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(rev.comment),
                        ],
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? AppTheme.navy,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
