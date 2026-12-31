import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/config/app_config.dart';
import '../models/chat_models.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

class ChatRoomsNotifier extends AsyncNotifier<ChatRoomsPayload> {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  int _backoffSeconds = 1;
  bool _disposed = false;
  bool _paused = false;
  bool _wsConnected = false;
  String? _activeRoomId;
  final _eventCtrl = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _eventCtrl.stream;
  bool get isWsConnected => _wsConnected;

  void setActiveRoom(String? roomId) {
    _activeRoomId = roomId;
  }

  @override
  Future<ChatRoomsPayload> build() async {
    _disposed = false;
    ref.onDispose(_shutdown);

    final user = ref.watch(authProvider).value;
    if (user == null) {
      _disconnectWs();
      return const ChatRoomsPayload(rooms: [], totalUnread: 0);
    }

    final payload = await ref.watch(chatRepositoryProvider).listRooms();
    unawaited(_connectWs());
    return payload.copyWith(wsConnected: _wsConnected);
  }

  Future<void> refresh() async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      _disconnectWs();
      state = const AsyncData(ChatRoomsPayload(rooms: [], totalUnread: 0));
      return;
    }
    try {
      final payload = await ref.read(chatRepositoryProvider).listRooms();
      state = AsyncData(payload.copyWith(wsConnected: _wsConnected));
    } catch (_) {
      // Keep last known rooms on transient failure.
    }
  }

  /// The app went to the background. The server sends push alerts instead of socket messages.
  void pause() {
    _paused = true;
    _disconnectWs();
  }

  Future<void> resume() async {
    if (!_paused) return;
    _paused = false;
    _backoffSeconds = 1;
    await refresh();
    await _connectWs();
  }

  Future<void> _connectWs() async {
    if (_disposed || _paused || _channel != null) return;
    final user = ref.read(authProvider).value;
    if (user == null) return;

    try {
      final ticket = await ref.read(chatRepositoryProvider).requestWsTicket();
      if (_disposed || _paused || ref.read(authProvider).value == null) return;

      final uri = Uri.parse(
        '${AppConfig.apiWsUrl}?ticket=${Uri.encodeQueryComponent(ticket)}',
      );
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      try {
        await channel.ready;
      } catch (_) {
        _handleSocketClosed();
        return;
      }

      if (_disposed || _channel != channel) {
        unawaited(channel.sink.close());
        return;
      }

      _wsConnected = true;
      _backoffSeconds = 1;
      _updateConnectedFlag(true);

      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        sendWsCommand({'type': 'ping'});
      });

      _wsSub = channel.stream.listen(
        (raw) => _handleFrame(raw, user.id),
        onDone: _handleSocketClosed,
        onError: (_) => _handleSocketClosed(),
        cancelOnError: true,
      );
    } catch (_) {
      _handleSocketClosed();
    }
  }

  void _handleFrame(dynamic raw, String currentUserId) {
    try {
      final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
      _eventCtrl.add(decoded);

      final type = decoded['type'] as String?;
      if (type == 'message' && decoded['message'] is Map<String, dynamic>) {
        final msg = ChatMessageModel.fromJson(decoded['message'] as Map<String, dynamic>);
        final roomId = decoded['room_id'] as String? ?? msg.roomId;
        final isCurrent = _activeRoomId == roomId;
        final fromOther = msg.senderId != currentUserId;
        _applyMessagePreview(roomId, msg, incrementUnread: fromOther && !isCurrent);
      } else if (type == 'message_updated' && decoded['message'] is Map<String, dynamic>) {
        // Forwarded via _eventCtrl for open conversation screen to update bubble in-place.
      } else if (type == 'presence' && decoded['user_id'] is String) {
        final uid = decoded['user_id'] as String;
        final online = decoded['online'] as bool? ?? false;
        _applyPresence(uid, online);
      }
    } catch (_) {
      // Ignore malformed frames.
    }
  }

  void _applyMessagePreview(
    String roomId,
    ChatMessageModel msg, {
    required bool incrementUnread,
  }) {
    final cur = state.value;
    if (cur == null) return;
    final idx = cur.rooms.indexWhere((r) => r.id == roomId);
    if (idx < 0) {
      unawaited(refresh());
      return;
    }
    final rawPreview = msg.body.isNotEmpty ? msg.body : '[${msg.messageType}]';
    final preview = rawPreview.length > 120 ? rawPreview.substring(0, 120) : rawPreview;
    final updated = List<ChatRoomSummary>.from(cur.rooms);
    final old = updated[idx];
    updated[idx] = old.copyWith(
      lastMessagePreview: preview,
      lastMessageAt: msg.createdAt,
      unreadCount: incrementUnread ? old.unreadCount + 1 : (_activeRoomId == roomId ? 0 : old.unreadCount),
    );
    updated.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    final total = updated.fold<int>(0, (sum, r) => sum + r.unreadCount);
    state = AsyncData(cur.copyWith(rooms: updated, totalUnread: total));
  }

  void setCounterpartBlocked(String userId, bool blockedByMe) {
    final cur = state.value;
    if (cur == null) return;
    final updated = cur.rooms
        .map((r) => r.counterpartId == userId ? r.copyWith(isBlockedByMe: blockedByMe) : r)
        .toList();
    state = AsyncData(cur.copyWith(rooms: updated));
  }

  void _applyPresence(String userId, bool online) {
    final cur = state.value;
    if (cur == null) return;
    final updated = cur.rooms
        .map((r) => r.counterpartId == userId ? r.copyWith(counterpartOnline: online) : r)
        .toList();
    state = AsyncData(cur.copyWith(rooms: updated));
  }

  void upsertRoomAndResetUnread(ChatRoomSummary room) {
    final cur = state.value;
    if (cur == null) {
      state = AsyncData(ChatRoomsPayload(rooms: [room], totalUnread: room.unreadCount, wsConnected: _wsConnected));
      return;
    }
    final existing = cur.rooms.where((r) => r.id != room.id).toList();
    final updated = [room, ...existing]
      ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    final total = updated.fold<int>(0, (sum, r) => sum + r.unreadCount);
    state = AsyncData(cur.copyWith(rooms: updated, totalUnread: total));
  }

  void markRoomReadLocal(String roomId) {
    final cur = state.value;
    if (cur == null) return;
    final updated = cur.rooms
        .map((r) => r.id == roomId ? r.copyWith(unreadCount: 0) : r)
        .toList();
    final total = updated.fold<int>(0, (sum, r) => sum + r.unreadCount);
    state = AsyncData(cur.copyWith(rooms: updated, totalUnread: total));
  }

  bool sendWsCommand(Map<String, dynamic> cmd) {
    final ch = _channel;
    if (ch == null || !_wsConnected) return false;
    try {
      ch.sink.add(jsonEncode(cmd));
      return true;
    } catch (_) {
      return false;
    }
  }

  void _updateConnectedFlag(bool connected) {
    final cur = state.value;
    if (cur != null) {
      state = AsyncData(cur.copyWith(wsConnected: connected));
    }
  }

  void _handleSocketClosed() {
    _wsSub?.cancel();
    _wsSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _channel = null;
    _wsConnected = false;
    if (!_disposed) {
      _updateConnectedFlag(false);
      if (ref.read(authProvider).value != null) {
        final delay = _backoffSeconds;
        _backoffSeconds = (_backoffSeconds * 2).clamp(1, 15);
        _reconnectTimer?.cancel();
        _reconnectTimer = Timer(Duration(seconds: delay), () {
          unawaited(_connectWs());
        });
      }
    }
  }

  void _disconnectWs() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _wsSub?.cancel();
    _wsSub = null;
    final ch = _channel;
    _channel = null;
    _wsConnected = false;
    if (ch != null) {
      unawaited(ch.sink.close());
    }
  }

  void _shutdown() {
    _disposed = true;
    _disconnectWs();
    if (!_eventCtrl.isClosed) {
      unawaited(_eventCtrl.close());
    }
  }
}

final chatRoomsProvider = AsyncNotifierProvider<ChatRoomsNotifier, ChatRoomsPayload>(
  ChatRoomsNotifier.new,
);
