import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../models/inquiry_model.dart';
import '../../providers/core_providers.dart';

class InquiriesScreen extends ConsumerStatefulWidget {
  const InquiriesScreen({super.key});

  @override
  ConsumerState<InquiriesScreen> createState() => _InquiriesScreenState();
}

class _InquiriesScreenState extends ConsumerState<InquiriesScreen> {
  late Future<MyInquiriesPayload> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(inquiryRepositoryProvider).getMyInquiries();
  }

  void _reload() {
    setState(() {
      _future = ref.read(inquiryRepositoryProvider).getMyInquiries();
    });
  }

  void _openThread(InquiryModel inq) {
    final l10n = AppLocalizations.of(context);
    final replyCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SizedBox(
            height: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  inq.propertyName ?? l10n.tr('inquiries'),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: FutureBuilder<List<InquiryReplyModel>>(
                    future: ref.read(inquiryRepositoryProvider).getReplies(inq.id),
                    builder: (_, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final replies = snap.data ?? [];
                      if (replies.isEmpty) {
                        return Center(child: Text(l10n.tr('noInquiries')));
                      }
                      return ListView.builder(
                        itemCount: replies.length,
                        itemBuilder: (_, i) {
                          final r = replies[i];
                          return ListTile(
                            dense: true,
                            title: Text('${r.senderName} (${r.senderRole})', style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(r.message),
                          );
                        },
                      );
                    },
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: replyCtrl,
                        decoration: InputDecoration(hintText: l10n.tr('replyHint')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        if (replyCtrl.text.trim().isEmpty) return;
                        await ref.read(inquiryRepositoryProvider).sendReply(inq.id, replyCtrl.text);
                        replyCtrl.clear();
                        setSheetState(() {});
                        _reload();
                      },
                      child: Text(l10n.tr('sendReply')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<InquiryModel> items, bool isOwner) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return Center(child: Text(l10n.tr('noInquiries')));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final inq = items[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        inq.propertyName ?? inq.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Chip(
                      label: Text(inq.appointmentStatus, style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                Text('${inq.name} • ${inq.phone}', style: Theme.of(context).textTheme.bodySmall),
                if (inq.preferredDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '📅 ${inq.preferredDate} ${inq.preferredTime ?? ''}',
                      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (inq.message.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(inq.message),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.reply, size: 16),
                      label: Text('${l10n.tr('sendReply')} (${inq.replyCount})'),
                      onPressed: () => _openThread(inq),
                    ),
                    if (isOwner && inq.appointmentStatus != 'confirmed')
                      FilledButton.tonal(
                        onPressed: () async {
                          await ref.read(inquiryRepositoryProvider).updateAppointment(inq.id, 'confirmed');
                          _reload();
                        },
                        child: Text(l10n.tr('confirmViewing')),
                      ),
                    if (isOwner && inq.appointmentStatus == 'pending')
                      TextButton(
                        onPressed: () async {
                          await ref.read(inquiryRepositoryProvider).updateAppointment(inq.id, 'declined');
                          _reload();
                        },
                        child: Text(l10n.tr('declineViewing')),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tr('inquiries')),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.tr('receivedTab')),
              Tab(text: l10n.tr('sentTab')),
            ],
          ),
        ),
        body: FutureBuilder<MyInquiriesPayload>(
          future: _future,
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(child: Text(snap.error.toString()));
            }
            final data = snap.data ?? const MyInquiriesPayload(received: [], sent: []);
            return TabBarView(
              children: [
                _buildList(data.received, true),
                _buildList(data.sent, false),
              ],
            );
          },
        ),
      ),
    );
  }
}
