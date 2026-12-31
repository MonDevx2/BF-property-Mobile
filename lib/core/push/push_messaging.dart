import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Push alerts from the phone's side. Tests replace it, and so does an app built without Firebase.
abstract class PushMessaging {
  const PushMessaging();

  /// True when this app was built with a Firebase project.
  bool get isSupported;

  /// `android` or `ios`, as the API calls them.
  String get platform;

  /// Asks for permission and gives this phone's address. Null when the person says no.
  Future<String?> requestToken();

  /// Makes the phone's address useless, so that nothing more arrives here.
  Future<void> forget();

  Stream<String> get tokenChanges;

  /// The `link` of alerts that were tapped while the app was in the background.
  Stream<String> get openedLinks;

  /// The `link` of the alert that started the app.
  Future<String?> initialLink();

  /// Fires when an alert arrives while the app is open. The phone shows nothing then.
  Stream<void> get arrivals;
}

class NoPushMessaging extends PushMessaging {
  const NoPushMessaging();

  @override
  bool get isSupported => false;
  @override
  String get platform => 'android';
  @override
  Future<String?> requestToken() async => null;
  @override
  Future<void> forget() async {}
  @override
  Stream<String> get tokenChanges => const Stream.empty();
  @override
  Stream<String> get openedLinks => const Stream.empty();
  @override
  Future<String?> initialLink() async => null;
  @override
  Stream<void> get arrivals => const Stream.empty();
}

/// The server addresses phones by token, so this uses Firebase's token calls and not its
/// newer registration IDs.
class FirebasePushMessaging extends PushMessaging {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  const FirebasePushMessaging._();

  /// Starts Firebase when the build has a project, and otherwise goes on without alerts.
  static Future<PushMessaging> start() async {
    final configured =
        _apiKey.isNotEmpty && _appId.isNotEmpty && _senderId.isNotEmpty && _projectId.isNotEmpty;
    final onPhone = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
    if (!configured || !onPhone) return const NoPushMessaging();
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _senderId,
          projectId: _projectId,
        ),
      );
      return const FirebasePushMessaging._();
    } catch (e) {
      debugPrint('Push alerts are off: $e');
      return const NoPushMessaging();
    }
  }

  static String? _link(RemoteMessage? message) => message?.data['link'] as String?;

  @override
  bool get isSupported => true;

  @override
  String get platform => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  Future<String?> requestToken() async {
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return null;
    await messaging.setAutoInitEnabled(true);
    // ignore: deprecated_member_use
    return messaging.getToken();
  }

  @override
  Future<void> forget() async {
    await FirebaseMessaging.instance.setAutoInitEnabled(false);
    // ignore: deprecated_member_use
    await FirebaseMessaging.instance.deleteToken();
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenChanges => FirebaseMessaging.instance.onTokenRefresh;

  @override
  Stream<String> get openedLinks => FirebaseMessaging.onMessageOpenedApp
      .map(_link)
      .where((link) => link != null)
      .cast<String>();

  @override
  Future<String?> initialLink() async => _link(await FirebaseMessaging.instance.getInitialMessage());

  @override
  Stream<void> get arrivals => FirebaseMessaging.onMessage;
}
