import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../models/exchange_rates.dart';
import '../../providers/auth_provider.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/push_provider.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _refreshing = false;
  bool _pushBusy = false;

  Future<void> _togglePush(bool enable) async {
    if (_pushBusy) return;
    final blocked = AppLocalizations.of(context).tr('pushAlertsBlocked');
    setState(() => _pushBusy = true);
    String? problem;
    try {
      if (!await ref.read(pushProvider.notifier).setEnabled(enable)) problem = blocked;
    } catch (e) {
      problem = e.toString();
    } finally {
      if (mounted) setState(() => _pushBusy = false);
    }
    if (problem != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  Future<void> _refreshRates() async {
    setState(() => _refreshing = true);
    try {
      await ref.read(exchangeRatesProvider.notifier).refresh(force: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final fx = ref.watch(exchangeRatesProvider).value ?? ExchangeRates.fallback();
    final user = ref.watch(authProvider).value;
    final push = ref.watch(pushProvider).value ?? const PushState();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.translate_outlined, size: 20, color: AppTheme.navy),
                      const SizedBox(width: 8),
                      Text(
                        l10n.tr('language'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'th', label: Text('TH')),
                        ButtonSegment(value: 'en', label: Text('EN')),
                        ButtonSegment(value: 'zh', label: Text('ZH')),
                      ],
                      selected: {settings.locale.languageCode},
                      onSelectionChanged: (s) => notifier.setLocale(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.currency_exchange, size: 20, color: AppTheme.teal),
                      const SizedBox(width: 8),
                      Text(
                        l10n.tr('currency'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (fx.isLive ? const Color(0xFF16A34A) : Colors.orange).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          fx.isLive ? l10n.tr('liveRates') : l10n.tr('fxFallback'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: fx.isLive ? const Color(0xFF15803D) : Colors.orange.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'THB', label: Text('฿ THB')),
                        ButtonSegment(value: 'USD', label: Text(r'$ USD')),
                        ButtonSegment(value: 'CNY', label: Text('¥ CNY')),
                      ],
                      selected: {settings.currency},
                      onSelectionChanged: (s) {
                        final next = s.first;
                        notifier.setCurrency(next);
                        if (next != 'THB') {
                          _refreshRates();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              fx.rateLine('USD'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              fx.rateLine('CNY'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${l10n.tr('fxSource')}: ${fx.source}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _refreshing ? null : _refreshRates,
                            icon: _refreshing
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.refresh, size: 18),
                            label: Text(l10n.tr('refreshRates')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.palette_outlined, size: 20, color: AppTheme.navy),
                      const SizedBox(width: 8),
                      Text(
                        l10n.tr('theme'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System')),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (s) => notifier.setThemeMode(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (push.available) ...[
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined, color: AppTheme.teal),
                title: Text(l10n.tr('pushAlerts')),
                subtitle: Text(l10n.tr('pushAlertsDesc')),
                value: push.enabled,
                onChanged: _pushBusy ? null : _togglePush,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.shield_outlined, color: AppTheme.navy),
                  title: Text(l10n.tr('privacy')),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl), mode: LaunchMode.externalApplication),
                ),
                if (user != null) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                    title: Text(
                      l10n.tr('deleteAccountLink'),
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/delete-account'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
