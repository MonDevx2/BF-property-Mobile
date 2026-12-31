import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/open_website.dart';
import '../core/push/alert_link.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/core_providers.dart';
import '../providers/engagement_providers.dart';
import '../providers/push_provider.dart';
import '../providers/settings_provider.dart';
import '../router/app_router.dart';

/// Reacts to what happens around the screens: the app leaving and coming back,
/// push alerts, and a new language or account.
class AppEvents extends ConsumerStatefulWidget {
  final Widget child;

  const AppEvents({super.key, required this.child});

  @override
  ConsumerState<AppEvents> createState() => _AppEventsState();
}

class _AppEventsState extends ConsumerState<AppEvents> {
  static const _kLocaleSent = 'bf_locale_sent';

  late final AppLifecycleListener _lifecycle;
  final _subscriptions = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);

    final messaging = ref.read(pushMessagingProvider);
    _subscriptions
      ..add(messaging.openedLinks.listen(_openAlert))
      ..add(messaging.arrivals.listen((_) => ref.read(notificationsProvider.notifier).refresh()));
    unawaited(messaging.initialLink().then((link) => link == null ? null : _openAlert(link)));

    ref
      ..listenManual(authProvider, (_, user) => _sendLocale(user.value), fireImmediately: true)
      ..listenManual(settingsProvider.select((s) => s.locale), (_, __) => _sendLocale(ref.read(authProvider).value));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  // Riverpod 3.5 names a replacement, provider.exist, that it does not export yet.
  // ignore: deprecated_member_use
  bool get _chatStarted => ref.exists(chatRoomsProvider);

  void _onHide() {
    if (_chatStarted) ref.read(chatRoomsProvider.notifier).pause();
  }

  Future<void> _onShow() async {
    if (_chatStarted) unawaited(ref.read(chatRoomsProvider.notifier).resume());
    final user = ref.read(authProvider).value;
    if (user == null) return;
    unawaited(ref.read(notificationsProvider.notifier).refresh());

    // The link that confirms an email opens the website, so the app looks again.
    if (user.isEmailVerified) return;
    try {
      final fresh = await ref.read(userRepositoryProvider).getMe();
      if (mounted && fresh.isEmailVerified) ref.read(authProvider.notifier).setUser(fresh);
    } catch (_) {
      // Offline. The next return tries again.
    }
  }

  Future<void> _openAlert(String link) async {
    if (webPathFor(link) case final web?) return openWebsite(web);
    final path = appPathFor(link);
    if (path == null) return;
    // An alert can start the app before it knows who is signed in.
    await ref.read(authProvider.future).catchError((_) => null);
    if (!mounted) return;
    final router = ref.read(routerProvider);
    isTabPath(path) ? router.go(path) : unawaited(router.push(path));
  }

  /// Mails and alerts come in the language of the app. Sent once per choice, so the app
  /// does not undo a language that was picked on the website later.
  Future<void> _sendLocale(UserModel? user) async {
    if (user == null) return;
    final code = ref.read(settingsProvider).locale.languageCode;
    final prefs = ref.read(sharedPrefsProvider);
    final choice = '${user.id}:$code';
    if (prefs.getString(_kLocaleSent) == choice) return;
    try {
      await ref.read(userRepositoryProvider).setLocale(code);
      await prefs.setString(_kLocaleSent, choice);
    } catch (_) {
      // Offline, or a server from before mails had a language. The next start tries again.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
