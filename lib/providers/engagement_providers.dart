import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/engagement_models.dart';
import '../models/property_model.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

class CompareNotifier extends Notifier<List<PropertyModel>> {
  @override
  List<PropertyModel> build() => const [];

  /// Toggles a property in the comparison list (maximum 3 items).
  /// Returns true if added, false if removed or cap reached.
  bool toggle(PropertyModel prop) {
    if (state.any((p) => p.id == prop.id)) {
      state = state.where((p) => p.id != prop.id).toList();
      return false;
    }
    if (state.length >= 3) {
      return false;
    }
    state = [...state, prop];
    return true;
  }

  void remove(String id) {
    state = state.where((p) => p.id != id).toList();
  }

  void clear() {
    state = const [];
  }
}

final compareProvider = NotifierProvider<CompareNotifier, List<PropertyModel>>(
  CompareNotifier.new,
);

class NotificationsNotifier extends AsyncNotifier<NotificationsPayload> {
  @override
  Future<NotificationsPayload> build() async {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return const NotificationsPayload(items: [], unreadCount: 0);
    }
    return ref.watch(alertsRepositoryProvider).listNotifications();
  }

  Future<void> refresh() async {
    final user = ref.read(authProvider).value;
    if (user == null) return;
    state = await AsyncValue.guard(
      () => ref.read(alertsRepositoryProvider).listNotifications(),
    );
  }

  Future<void> markRead(String id) async {
    await ref.read(alertsRepositoryProvider).markRead(id);
    final cur = state.value;
    if (cur == null) return;
    final items = cur.items.map((n) => n.id == id ? n.copyWith(isRead: true) : n).toList();
    state = AsyncData(
      NotificationsPayload(
        items: items,
        unreadCount: items.where((n) => !n.isRead).length,
      ),
    );
  }

  Future<void> markAllRead() async {
    await ref.read(alertsRepositoryProvider).markAllRead();
    final cur = state.value;
    if (cur == null) return;
    state = AsyncData(
      NotificationsPayload(
        items: cur.items.map((n) => n.copyWith(isRead: true)).toList(),
        unreadCount: 0,
      ),
    );
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, NotificationsPayload>(
  NotificationsNotifier.new,
);

final savedSearchesProvider = FutureProvider<List<SavedSearchModel>>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return const [];
  return ref.watch(alertsRepositoryProvider).listSavedSearches();
});

final ownerAnalyticsProvider = FutureProvider<OwnerAnalyticsModel?>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return null;
  final json = await ref.watch(propertyRepositoryProvider).getOwnerAnalytics();
  return OwnerAnalyticsModel.fromJson(json);
});
