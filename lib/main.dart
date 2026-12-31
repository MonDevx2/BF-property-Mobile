import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/l10n/app_localizations.dart';
import 'core/push/push_messaging.dart';
import 'core/theme/app_theme.dart';
import 'providers/core_providers.dart';
import 'providers/push_provider.dart';
import 'providers/settings_provider.dart';
import 'router/app_router.dart';
import 'widgets/app_events.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final push = await FirebasePushMessaging.start();

  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        pushMessagingProvider.overrideWithValue(push),
      ],
      child: const BfPropertyApp(),
    ),
  );
}

class BfPropertyApp extends ConsumerWidget {
  const BfPropertyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'BF-property',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (_, child) => AppEvents(child: child ?? const SizedBox.shrink()),
    );
  }
}
