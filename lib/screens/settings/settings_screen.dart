import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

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
                  Text(l10n.tr('language'), style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'th', label: Text('TH')),
                      ButtonSegment(value: 'en', label: Text('EN')),
                      ButtonSegment(value: 'zh', label: Text('ZH')),
                    ],
                    selected: {settings.locale.languageCode},
                    onSelectionChanged: (s) => notifier.setLocale(s.first),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.tr('currency'), style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'THB', label: Text('฿ THB')),
                      ButtonSegment(value: 'USD', label: Text(r'$ USD')),
                      ButtonSegment(value: 'CNY', label: Text('¥ CNY')),
                    ],
                    selected: {settings.currency},
                    onSelectionChanged: (s) => notifier.setCurrency(s.first),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.tr('theme'), style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('System')),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) => notifier.setThemeMode(s.first),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
