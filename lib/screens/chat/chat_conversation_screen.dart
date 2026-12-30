import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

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
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<ChatMessageModel> _messages = const [];
  bool _loading = true;
  bool _sending = false;
  bool _searchOpen = false;
  bool _counterpartTyping = false;
  bool _isTypingSent = false;
  Timer? _typingStopTimer;
  Timer? _searchDebounce;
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
    _searchDebounce?.cancel();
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
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({String? q}) async {
    try {
      final msgs = await ref
          .read(chatRepositoryProvider)
          .listMessages(widget.roomId, limit: 100, q: q);
      if (!mounted) return;
      setState(() {
        _messages = msgs;
        _loading = false;
      });
      if (q == null || q.trim().isEmpty) {
        _markRead();
        _scrollToBottom();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      unawaited(_loadMessages(q: val));
    });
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
    } else if (type == 'message_updated' &&
        ev['room_id'] == widget.roomId &&
        ev['message'] is Map<String, dynamic>) {
      final updated = ChatMessageModel.fromJson(ev['message'] as Map<String, dynamic>);
      setState(() {
        _messages = _messages.map((m) => m.id == updated.id ? updated : m).toList();
      });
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

  Future<void> _sendRich({
    required String body,
    String messageType = 'text',
    Map<String, dynamic>? metadata,
  }) async {
    setState(() => _sending = true);
    try {
      final created = await ref.read(chatRepositoryProvider).sendMessage(
            widget.roomId,
            body,
            messageType: messageType,
            metadata: metadata,
          );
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
          'message_type': 'text',
        }) ??
        false;
    if (sentWs) return;
    await _sendRich(body: body);
  }

  Future<void> _pickAndSendImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
      if (picked == null) return;
      setState(() => _sending = true);
      final bytes = await picked.readAsBytes();
      final urls = await ref
          .read(chatRepositoryProvider)
          .uploadChatImage(bytes, picked.name.isNotEmpty ? picked.name : 'chat.jpg');
      await _sendRich(
        body: picked.name.isNotEmpty ? picked.name : 'Photo',
        messageType: 'image',
        metadata: urls,
      );
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openLocationDialog(ChatRoomSummary? room) async {
    final labelCtrl = TextEditingController(text: room?.propertyName ?? '');
    final latCtrl = TextEditingController(text: '13.7367');
    final lngCtrl = TextEditingController(text: '100.5608');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx).tr('shareLocation')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label')),
            TextField(controller: latCtrl, decoration: const InputDecoration(labelText: 'Latitude')),
            TextField(controller: lngCtrl, decoration: const InputDecoration(labelText: 'Longitude')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppLocalizations.of(ctx).tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppLocalizations.of(ctx).tr('confirm'))),
        ],
      ),
    );
    if (ok == true) {
      final lat = double.tryParse(latCtrl.text.trim());
      final lng = double.tryParse(lngCtrl.text.trim());
      if (lat != null && lng != null) {
        await _sendRich(
          body: labelCtrl.text.trim(),
          messageType: 'location',
          metadata: {'latitude': lat, 'longitude': lng, 'label': labelCtrl.text.trim()},
        );
      }
    }
  }

  Future<void> _openViewingCardDialog() async {
    final dateCtrl = TextEditingController(text: '2027-01-15');
    final timeCtrl = TextEditingController(text: '10:00 - 11:00');
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx).tr('sendViewingCard')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'YYYY-MM-DD')),
            TextField(controller: timeCtrl, decoration: const InputDecoration(labelText: 'Time slot')),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Note')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppLocalizations.of(ctx).tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppLocalizations.of(ctx).tr('confirm'))),
        ],
      ),
    );
    if (ok == true && dateCtrl.text.trim().isNotEmpty && timeCtrl.text.trim().isNotEmpty) {
      await _sendRich(
        body: noteCtrl.text.trim(),
        messageType: 'viewing_card',
        metadata: {
          'viewing_date': dateCtrl.text.trim(),
          'viewing_time': timeCtrl.text.trim(),
          'note': noteCtrl.text.trim(),
        },
      );
    }
  }

  Future<void> _decideViewing(String msgId, String status) async {
    try {
      final updated = await ref
          .read(chatRepositoryProvider)
          .updateViewingCardStatus(widget.roomId, msgId, status);
      if (!mounted) return;
      setState(() {
        _messages = _messages.map((m) => m.id == msgId ? updated : m).toList();
      });
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
      }
    }
  }

  Future<void> _toggleBlock(ChatRoomSummary room) async {
    try {
      if (room.isBlockedByMe) {
        await ref.read(chatRepositoryProvider).unblockUser(room.counterpartId);
        _chatNotifier?.setCounterpartBlocked(room.counterpartId, false);
      } else {
        await ref.read(chatRepositoryProvider).blockUser(room.counterpartId, reason: 'user_action');
        _chatNotifier?.setCounterpartBlocked(room.counterpartId, true);
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
      }
    }
  }

  Future<void> _openReportSheet() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in ['spam', 'scam', 'harassment', 'inappropriate'])
            ListTile(
              title: Text(r),
              onTap: () => Navigator.pop(ctx, r),
            ),
        ],
      ),
    );
    if (reason == null) return;
    try {
      await ref.read(chatRepositoryProvider).reportRoom(widget.roomId, reason: reason);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).tr('reportSent'))),
        );
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
      }
    }
  }

  void _showAttachmentSheet(ChatRoomSummary? room) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined, color: AppTheme.navy),
              title: Text(l10n.tr('attachImage')),
              onTap: () {
                Navigator.pop(ctx);
                unawaited(_pickAndSendImage());
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_on_outlined, color: AppTheme.teal),
              title: Text(l10n.tr('shareLocation')),
              onTap: () {
                Navigator.pop(ctx);
                unawaited(_openLocationDialog(room));
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined, color: Color(0xFFD97706)),
              title: Text(l10n.tr('sendViewingCard')),
              onTap: () {
                Navigator.pop(ctx);
                unawaited(_openViewingCardDialog());
              },
            ),
          ],
        ),
      ),
    );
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

  Widget _buildBubbleContent(BuildContext context, ChatMessageModel msg, bool isMine) {
    final l10n = AppLocalizations.of(context);
    final meta = msg.metadata;

    if (msg.messageType == 'image' && meta['image_url'] is String) {
      final url = AppConfig.resolveImageUrl(meta['thumbnail_url'] as String? ?? meta['image_url'] as String);
      final full = AppConfig.resolveImageUrl(meta['image_url'] as String);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (url.isNotEmpty)
            GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  child: InteractiveViewer(child: Image.network(full)),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  url,
                  width: 220,
                  height: 160,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          if (msg.body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              msg.body,
              style: TextStyle(color: isMine ? Colors.white : Theme.of(context).colorScheme.onSurface),
            ),
          ],
        ],
      );
    }

    if (msg.messageType == 'location' && meta['latitude'] is num && meta['longitude'] is num) {
      final lat = (meta['latitude'] as num).toDouble();
      final lng = (meta['longitude'] as num).toDouble();
      final label = (meta['label'] as String?)?.trim() ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_pin, size: 18, color: isMine ? Colors.amberAccent : AppTheme.teal),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label.isNotEmpty ? label : l10n.tr('shareLocation'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isMine ? Colors.white : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
            style: TextStyle(fontSize: 12, color: isMine ? Colors.white70 : Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              foregroundColor: isMine ? Colors.white : AppTheme.teal,
            ),
            icon: const Icon(Icons.open_in_new, size: 14),
            label: Text(l10n.tr('openMaps'), style: const TextStyle(fontSize: 12)),
            onPressed: () => launchUrl(
              Uri.parse('https://www.google.com/maps?q=$lat,$lng'),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      );
    }

    if (msg.messageType == 'viewing_card') {
      final date = meta['viewing_date'] as String? ?? '';
      final time = meta['viewing_time'] as String? ?? '';
      final note = meta['note'] as String? ?? '';
      final status = meta['status'] as String? ?? 'pending';
      final badgeColor = status == 'confirmed'
          ? const Color(0xFF059669)
          : status == 'declined'
              ? const Color(0xFFDC2626)
              : const Color(0xFFD97706);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_month, size: 16, color: isMine ? Colors.amberAccent : AppTheme.navy),
              const SizedBox(width: 5),
              Text(
                l10n.tr('viewingCardTitle'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: isMine ? Colors.white : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$date · $time',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: isMine ? Colors.white : Theme.of(context).colorScheme.onSurface,
            ),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              note,
              style: TextStyle(fontSize: 12, color: isMine ? Colors.white70 : Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              status.toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
          if (!isMine && status == 'pending') ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () => unawaited(_decideViewing(msg.id, 'confirmed')),
                  child: Text(l10n.tr('confirmViewing'), style: const TextStyle(fontSize: 12)),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () => unawaited(_decideViewing(msg.id, 'declined')),
                  child: Text(l10n.tr('declineViewing'), style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ],
      );
    }

    return Text(
      msg.body,
      style: TextStyle(
        color: isMine ? Colors.white : Theme.of(context).colorScheme.onSurface,
        fontSize: 14,
      ),
    );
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
        actions: [
          IconButton(
            icon: Icon(_searchOpen ? Icons.search_off : Icons.search),
            onPressed: () {
              setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) {
                  _searchCtrl.clear();
                  unawaited(_loadMessages());
                }
              });
            },
          ),
          if (room != null)
            PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'block') unawaited(_toggleBlock(room!));
                if (val == 'report') unawaited(_openReportSheet());
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'block',
                  child: Text(room!.isBlockedByMe ? l10n.tr('unblockUser') : l10n.tr('blockUser')),
                ),
                PopupMenuItem(
                  value: 'report',
                  child: Text(l10n.tr('reportUser')),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          if (_searchOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 18),
                  hintText: l10n.tr('searchMessages'),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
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
                                maxWidth: MediaQuery.of(context).size.width * 0.78,
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
                                  _buildBubbleContent(context, msg, isMine),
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
          if (room?.isBlocked == true)
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                color: Colors.red.withValues(alpha: 0.1),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.block, color: Colors.red, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('blockedBanner'),
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                    if (room!.isBlockedByMe)
                      TextButton(
                        onPressed: () => unawaited(_toggleBlock(room!)),
                        child: Text(l10n.tr('unblockUser')),
                      ),
                  ],
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: AppTheme.navy),
                      onPressed: _sending ? null : () => _showAttachmentSheet(room),
                    ),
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
