import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/push/push_messaging.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

/// main() replaces this when the app was built with a Firebase project.
final pushMessagingProvider = Provider<PushMessaging>((ref) => const NoPushMessaging());

/// This phone's place in the account's list of devices.
class PushDevice {
  static const _kDeviceId = 'bf_push_device';

  final Ref _ref;

  PushDevice(this._ref);

  bool get isOn => id != null;
  String? get id => _ref.read(sharedPrefsProvider).getString(_kDeviceId);

  /// False when the person does not allow notifications.
  Future<bool> turnOn() async {
    final token = await _ref.read(pushMessagingProvider).requestToken();
    if (token == null) return false;
    await register(token);
    return true;
  }

  Future<void> register(String token) async {
    final device = await _ref.read(alertsRepositoryProvider).registerPushDevice(
          platform: _ref.read(pushMessagingProvider).platform,
          endpointOrToken: token,
        );
    await _ref.read(sharedPrefsProvider).setString(_kDeviceId, device.id);
  }

  Future<void> turnOff() async {
    final device = id;
    if (device == null) return;
    await _ref.read(alertsRepositoryProvider).deletePushDevice(device);
    await forget();
  }

  /// For when the server no longer knows this phone, or cannot be asked.
  Future<void> forget() async {
    if (id == null) return;
    await _ref.read(sharedPrefsProvider).remove(_kDeviceId);
    await _ref.read(pushMessagingProvider).forget();
  }
}

final pushDeviceProvider = Provider<PushDevice>(PushDevice.new);

class PushState {
  /// The build has a Firebase project, and the server can send to phones.
  final bool available;
  final bool enabled;

  const PushState({this.available = false, this.enabled = false});
}

class PushNotifier extends AsyncNotifier<PushState> {
  @override
  Future<PushState> build() async {
    final userId = ref.watch(authProvider.select((u) => u.value?.id));
    final messaging = ref.watch(pushMessagingProvider);
    if (userId == null || !messaging.isSupported) return const PushState();

    final alerts = ref.watch(alertsRepositoryProvider);
    if (!await alerts.canPushToPhones()) return const PushState();

    final device = ref.watch(pushDeviceProvider);
    final changes = messaging.tokenChanges.listen((token) {
      if (device.isOn) unawaited(device.register(token).catchError((_) {}));
    });
    ref.onDispose(changes.cancel);

    final known = device.isOn && (await alerts.listPushDevices()).any((d) => d.id == device.id && d.enabled);
    return PushState(available: true, enabled: known);
  }

  /// False when the person does not allow notifications on this phone.
  Future<bool> setEnabled(bool on) async {
    final device = ref.read(pushDeviceProvider);
    if (!on) {
      await device.turnOff();
    } else if (!await device.turnOn()) {
      return false;
    }
    state = AsyncData(PushState(available: true, enabled: on));
    return true;
  }
}

final pushProvider = AsyncNotifierProvider<PushNotifier, PushState>(PushNotifier.new);
