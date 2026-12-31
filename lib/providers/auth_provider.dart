import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import 'core_providers.dart';
import 'push_provider.dart';

class AuthNotifier extends AsyncNotifier<UserModel?> {
  @override
  Future<UserModel?> build() async {
    return ref.watch(authRepositoryProvider).restoreSession();
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final tokens = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
          );
      return tokens.user;
    });
  }

  Future<void> register(String displayName, String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final tokens = await ref.read(authRepositoryProvider).register(
            displayName: displayName,
            email: email,
            password: password,
          );
      return tokens.user;
    });
  }

  Future<void> logout() async {
    final device = ref.read(pushDeviceProvider);
    try {
      await device.turnOff();
    } catch (_) {
      // Offline: the phone forgets its address instead, so nothing reaches it.
      await device.forget().catchError((_) {});
    }
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }

  Future<void> updateProfile({
    required String displayName,
    String? phone,
    int? gender,
    String? birthday,
  }) async {
    final updated = await ref.read(userRepositoryProvider).updateProfile(
          displayName: displayName,
          phone: phone,
          gender: gender,
          birthday: birthday,
        );
    state = AsyncData(updated);
  }

  Future<void> uploadAvatar(String filePath) async {
    final updated = await ref.read(userRepositoryProvider).uploadAvatar(filePath);
    state = AsyncData(updated);
  }

  Future<void> deleteAccount(String password) async {
    await ref.read(authRepositoryProvider).deleteAccount(password);
    await ref.read(pushDeviceProvider).forget().catchError((_) {});
    state = const AsyncData(null);
  }

  void setUser(UserModel user) {
    state = AsyncData(user);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(
  AuthNotifier.new,
);
