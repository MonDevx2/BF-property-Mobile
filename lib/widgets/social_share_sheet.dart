import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/l10n/app_localizations.dart';
import '../core/utils/social_share.dart';

Future<void> showSocialShareSheet(
  BuildContext context, {
  required String title,
  required String shareTitle,
  required String shareUrl,
  required String caption,
  List<String> hashtags = const [],
  String? ogImageUrl,
  void Function(String channel)? onChannelShared,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SocialShareSheet(
      title: title,
      shareTitle: shareTitle,
      shareUrl: shareUrl,
      caption: caption,
      hashtags: hashtags,
      ogImageUrl: ogImageUrl,
      onChannelShared: onChannelShared,
    ),
  );
}

class SocialShareSheet extends StatelessWidget {
  final String title;
  final String shareTitle;
  final String shareUrl;
  final String caption;
  final List<String> hashtags;
  final String? ogImageUrl;
  final void Function(String channel)? onChannelShared;

  const SocialShareSheet({
    super.key,
    required this.title,
    required this.shareTitle,
    required this.shareUrl,
    required this.caption,
    this.hashtags = const [],
    this.ogImageUrl,
    this.onChannelShared,
  });

  static const _channels = <({String key, String label, String badge, Color color})>[
    (key: 'line', label: 'LINE', badge: 'LINE', color: Color(0xFF06C755)),
    (key: 'facebook', label: 'Facebook', badge: 'FB', color: Color(0xFF1877F2)),
    (key: 'x', label: 'X', badge: 'X', color: Color(0xFF0F1419)),
    (key: 'whatsapp', label: 'WhatsApp', badge: 'WA', color: Color(0xFF25D366)),
    (key: 'telegram', label: 'Telegram', badge: 'TG', color: Color(0xFF229ED9)),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final targets = SocialShareHelper.buildTargets(
      url: shareUrl,
      title: shareTitle,
      caption: caption,
      hashtags: hashtags,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.share_rounded),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                shareTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.85,
                children: _channels.map((ch) {
                  return InkWell(
                    key: Key('share_channel_${ch.key}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: targets == null
                        ? null
                        : () async {
                            onChannelShared?.call(ch.key);
                            await launchUrl(
                              targets.byChannel(ch.key),
                              mode: LaunchMode.externalApplication,
                            );
                          },
                    child: Container(
                      decoration: BoxDecoration(
                        color: ch.color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            ch.badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ch.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  caption,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: const Key('share_copy_caption_btn'),
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                    label: Text(l10n.tr('copyCaption')),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: caption));
                      onChannelShared?.call('copy_caption');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('captionCopied'))),
                        );
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    key: const Key('share_copy_link_btn'),
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: Text(l10n.tr('copyLink')),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: shareUrl));
                      onChannelShared?.call('copy_link');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('linkCopied'))),
                        );
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: Text(l10n.tr('nativeShare')),
                    onPressed: () async {
                      onChannelShared?.call('native');
                      await SharePlus.instance.share(
                        ShareParams(text: caption, subject: shareTitle),
                      );
                    },
                  ),
                  if (ogImageUrl != null && SocialShareHelper.isValidShareUrl(ogImageUrl!))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.image_outlined, size: 18),
                      label: Text(l10n.tr('openShareCard')),
                      onPressed: () async {
                        onChannelShared?.call('download_card');
                        await launchUrl(
                          Uri.parse(ogImageUrl!),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
