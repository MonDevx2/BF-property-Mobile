import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/chat_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/settings_provider.dart';

class ChatConversationScreen extends ConsumerStatefulWidget {
  final String roomId;
  final ChatRoomSummary? initialRoom;

  const ChatConversationScreen({
    super.key,
    required this.roomId,
    this.initialRoom,
  });

  @override
  ConsumerState<ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState extends ConsumerState<ChatConversationScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<ChatMessageModel> _messages = const [];
  bool _loading = true;
  bool _sending = false;
  bool _counterpartTyping = false;
  bool _isTypingSent = false;
  Timer? _typingStopTimer;
  StreamSubscription<Map<String, dynamic>>? _eventSub;
  ChatRoomsNotifier? _chatNotifier;

  @override
  void initState() {
    super.initState();
    _chatNotifier = ref.read(chatRoomsProvider.notifier);
    _chatNotifier?.setActiveRoom(widget.roomId);
    _eventSub = _chatNotifier?.events.listen(_onWsEvent);
    unawaited(_loadMessages());
  }

  @override
  void dispose() {
    _typingStopTimer?.cancel();
    if (_isTypingSent) {
      _chatNotifier?.sendWsCommand({
        'type': 'typing',
        'room_id': widget.roomId,
        'is_typing': false,
      });
    }
    _eventSub?.cancel();
    _chatNotifier?.setActiveRoom(null);
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final msgs = await ref
          .read(chatRepositoryProvider)
          .listMessages(widget.roomId, limit: 100);
      if (!mounted) return;
      setState(() {
        _messages = msgs;
        _loading = false;
      });
      _markRead();
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _markRead() {
    final sent = _chatNotifier?.sendWsCommand({
          'type': 'mark_read',
          'room_id': widget.roomId,
        }) ??
        false;
    if (!sent) {
      unawaited(
        ref.read(chatRepositoryProvider).markRead(widget.roomId).catchError((_) {}),
      );
    }
    _chatNotifier?.markRoomReadLocal(widget.roomId);
  }

  void _onWsEvent(Map<String, dynamic> ev) {
    if (!mounted) return;
    final type = ev['type'] as String?;
    final currentUserId = ref.read(authProvider).value?.id;

    if (type == 'message' && ev['room_id'] == widget.roomId && ev['message'] is Map<String, dynamic>) {
      final incoming = ChatMessageModel.fromJson(ev['message'] as Map<String, dynamic>);
      if (!_messages.any((m) => m.id == incoming.id)) {
        setState(() {
          _messages = [..._messages, incoming];
          _counterpartTyping = false;
        });
        _scrollToBottom();
      }
      if (incoming.senderId != currentUserId) {
        _markRead();
      }
    } else if (type == 'typing' && ev['room_id'] == widget.roomId) {
      if (ev['user_id'] != currentUserId) {
        setState(() => _counterpartTyping = ev['is_typing'] as bool? ?? false);
      }
    } else if (type == 'read' && ev['room_id'] == widget.roomId) {
      final readAt = ev['read_at'] as String?;
      if (readAt != null && ev['reader_id'] != currentUserId) {
        setState(() {
          _messages = _messages
              .map((m) => m.senderId == currentUserId && m.readAt == null
                  ? m.copyWith(readAt: readAt)
                  : m)
              .toList();
        });
      }
    }
  }

  void _onTextChanged(String val) {
    if (val.trim().isNotEmpty && !_isTypingSent) {
      _isTypingSent = true;
      _chatNotifier?.sendWsCommand({
        'type': 'typing',
        'room_id': widget.roomId,
        'is_typing': true,
      });
    }
    _typingStopTimer?.cancel();
    _typingStopTimer = Timer(const Duration(seconds: 2), () {
      if (_isTypingSent) {
        _isTypingSent = false;
        _chatNotifier?.sendWsCommand({
          'type': 'typing',
          'room_id': widget.roomId,
          'is_typing': false,
        });
      }
    });
  }

  Future<void> _send() async {
    final body = _msgCtrl.text.trim();
    if (body.isEmpty || _sending) return;
    _msgCtrl.clear();
    _typingStopTimer?.cancel();
    if (_isTypingSent) {
      _isTypingSent = false;
      _chatNotifier?.sendWsCommand({
        'type': 'typing',
        'room_id': widget.roomId,
        'is_typing': false,
      });
    }

    final sentWs = _chatNotifier?.sendWsCommand({
          'type': 'send_message',
          'room_id': widget.roomId,
          'body': body,
        }) ??
        false;
    if (sentWs) return;

    setState(() => _sending = true);
    try {
      final created = await ref.read(chatRepositoryProvider).sendMessage(widget.roomId, body);
      if (!mounted) return;
      if (!_messages.any((m) => m.id == created.id)) {
        setState(() => _messages = [..._messages, created]);
      }
      _scrollToBottom();
      unawaited(_chatNotifier?.refresh());
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatClock(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;
    final roomsPayload = ref.watch(chatRoomsProvider).value;
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);

    ChatRoomSummary? room = widget.initialRoom;
    if (roomsPayload != null) {
      for (final r in roomsPayload.rooms) {
        if (r.id == widget.roomId) {
          room = r;
          break;
        }
      }
    }

    final imgUrl = AppConfig.resolveImageUrl(room?.propertyImage);
    final statusText = _counterpartTyping
        ? l10n.tr('typing')
        : (room?.counterpartOnline ?? false)
            ? l10n.tr('online')
            : l10n.tr('offline');

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.navy.withValues(alpha: 0.12),
                  child: Text(
                    (room?.counterpartName.isNotEmpty ?? false)
                        ? room!.counterpartName[0].toUpperCase()
                        : 'C',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (room?.counterpartOnline ?? false)
                          ? const Color(0xFF22C55E)
                          : const Color(0xFF94A3B8),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.surface,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room?.counterpartName ?? l10n.tr('chat'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      color: _counterpartTyping || (room?.counterpartOnline ?? false)
                          ? const Color(0xFF16A34A)
                          : Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (room != null)
            InkWell(
              onTap: () => context.push('/property/${room!.propertySlug}'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  border: Border(
                    bottom: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
                child: Row(
                  children: [
                    if (imgUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imgUrl,
                          width: 44,
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.home_outlined),
                        ),
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            room.propertyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          Text(
                            '${CurrencyFormatter.format(room.propertyPrice, settings.currency, customRates: rates)}${room.listingIntent == 'rent' ? '/mo' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.teal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.open_in_new, size: 16),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Text(
                          l10n.tr('noChats'),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        itemCount: _messages.length,
                        itemBuilder: (context, idx) {
                          final msg = _messages[idx];
                          final isMine = msg.senderId == user?.id;
                          return Align(
                            alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.76,
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                              decoration: BoxDecoration(
                                color: isMine
                                    ? AppTheme.navy
                                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(14),
                                  topRight: const Radius.circular(14),
                                  bottomLeft: Radius.circular(isMine ? 14 : 4),
                                  bottomRight: Radius.circular(isMine ? 4 : 14),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg.body,
                                    style: TextStyle(
                                      color: isMine
                                          ? Colors.white
                                          : Theme.of(context).colorScheme.onSurface,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _formatClock(msg.createdAt),
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isMine
                                              ? Colors.white70
                                              : Theme.of(context).colorScheme.outline,
                                        ),
                                      ),
                                      if (isMine) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          msg.readAt != null ? Icons.done_all : Icons.done,
                                          size: 13,
                                          color: msg.readAt != null
                                              ? const Color(0xFF5EEAD4)
                                              : Colors.white70,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      maxLength: 2000,
                      maxLines: 3,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onChanged: _onTextChanged,
                      onSubmitted: (_) => unawaited(_send()),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: l10n.tr('typeMessage'),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppTheme.teal),
                    onPressed: _sending ? null : () => unawaited(_send()),
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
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
