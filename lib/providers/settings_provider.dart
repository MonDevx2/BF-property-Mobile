import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core_providers.dart';

class SettingsState {
  final Locale locale;
  final ThemeMode themeMode;
  final String currency;
  final bool hasSeenOnboarding;

  const SettingsState({
    this.locale = const Locale('th'),
    this.themeMode = ThemeMode.system,
    this.currency = 'THB',
    this.hasSeenOnboarding = false,
  });

  SettingsState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? currency,
    bool? hasSeenOnboarding,
  }) {
    return SettingsState(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  static const _kLang = 'bf_lang';
  static const _kTheme = 'bf_theme';
  static const _kCurrency = 'bf_currency';
  static const _kOnboarding = 'bf_onboarding_seen';

  @override
  SettingsState build() {
    final prefs = ref.watch(sharedPrefsProvider);
    final lang = prefs.getString(_kLang) ?? 'th';
    final themeStr = prefs.getString(_kTheme) ?? 'system';
    final currency = prefs.getString(_kCurrency) ?? 'THB';
    final seen = prefs.getBool(_kOnboarding) ?? false;

    return SettingsState(
      locale: Locale(['th', 'en', 'zh'].contains(lang) ? lang : 'th'),
      themeMode: themeStr == 'dark'
          ? ThemeMode.dark
          : themeStr == 'light'
              ? ThemeMode.light
              : ThemeMode.system,
      currency: ['THB', 'USD', 'CNY'].contains(currency) ? currency : 'THB',
      hasSeenOnboarding: seen,
    );
  }

  Future<void> setLocale(String code) async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setString(_kLang, code);
    state = state.copyWith(locale: Locale(code));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = ref.read(sharedPrefsProvider);
    final raw = mode == ThemeMode.dark
        ? 'dark'
        : mode == ThemeMode.light
            ? 'light'
            : 'system';
    await prefs.setString(_kTheme, raw);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setCurrency(String currency) async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setString(_kCurrency, currency);
    state = state.copyWith(currency: currency);
  }

  Future<void> completeOnboarding() async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool(_kOnboarding, true);
    state = state.copyWith(hasSeenOnboarding: true);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
