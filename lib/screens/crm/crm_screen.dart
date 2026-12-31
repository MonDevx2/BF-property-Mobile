import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/growth_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/exchange_rates_provider.dart';
import '../../providers/settings_provider.dart';

final crmLeadsProvider = FutureProvider.autoDispose<List<AgentLead>>((ref) {
  return ref.watch(growthRepositoryProvider).listCrmLeads();
});

final crmCalendarProvider = FutureProvider.autoDispose<List<CalendarEventItem>>((ref) {
  return ref.watch(growthRepositoryProvider).listCrmCalendar();
});

class CrmScreen extends ConsumerStatefulWidget {
  const CrmScreen({super.key});

  @override
  ConsumerState<CrmScreen> createState() => _CrmScreenState();
}

class _CrmScreenState extends ConsumerState<CrmScreen> with SingleTickerProviderStateMixin {
  static const _stages = ['new', 'contacted', 'viewing', 'negotiating', 'closed', 'lost'];
  late final TabController _tabCtrl;
  String? _stageFilter;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  String _stageLabel(AppLocalizations l10n, String stage) {
    switch (stage) {
      case 'new':
        return l10n.tr('crmStageNew');
      case 'contacted':
        return l10n.tr('crmStageContacted');
      case 'viewing':
        return l10n.tr('crmStageViewing');
      case 'negotiating':
        return l10n.tr('crmStageNegotiating');
      case 'closed':
        return l10n.tr('crmStageClosed');
      default:
        return l10n.tr('crmStageLost');
    }
  }

  Color _stageColor(String stage) {
    switch (stage) {
      case 'new':
        return const Color(0xFF2563EB);
      case 'contacted':
        return const Color(0xFF0891B2);
      case 'viewing':
        return const Color(0xFF7C3AED);
      case 'negotiating':
        return const Color(0xFFD97706);
      case 'closed':
        return const Color(0xFF059669);
      default:
        return const Color(0xFF64748B);
    }
  }

  Future<void> _showAddLeadDialog() async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String stage = 'new';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(l10n.tr('crmAddLead')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: l10n.tr('crmContactName')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  decoration: InputDecoration(labelText: l10n.tr('phone')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(labelText: l10n.tr('email')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: budgetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.tr('crmBudget')),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: stage,
                  decoration: const InputDecoration(labelText: 'Stage'),
                  items: _stages
                      .map((s) => DropdownMenuItem(value: s, child: Text(_stageLabel(l10n, s))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => stage = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: l10n.tr('crmNotes')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tr('cancel'))),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim().isNotEmpty),
              child: Text(l10n.tr('save')),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await ref.read(growthRepositoryProvider).createCrmLead(
            contactName: nameCtrl.text.trim(),
            contactPhone: phoneCtrl.text.trim(),
            contactEmail: emailCtrl.text.trim(),
            stage: stage,
            budget: int.tryParse(budgetCtrl.text.trim()),
            notes: notesCtrl.text.trim(),
          );
      ref.invalidate(crmLeadsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('crmLeadSaved'))),
        );
      }
    }
  }

  Future<void> _copyIcs() async {
    final l10n = AppLocalizations.of(context);
    try {
      final ics = await ref.read(growthRepositoryProvider).exportCrmCalendarIcs();
      await Clipboard.setData(ClipboardData(text: ics));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('crmIcsCopied'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final leadsAsync = ref.watch(crmLeadsProvider);
    final canAddLeads = ref.watch(authProvider).value?.isAgent ?? false;
    final calAsync = ref.watch(crmCalendarProvider);
    final settings = ref.watch(settingsProvider);
    final rates = ref.watch(currentRatesMapProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('agentCrm')),
        actions: [
          IconButton(
            tooltip: l10n.tr('crmExportIcs'),
            icon: const Icon(Icons.event_available_outlined),
            onPressed: _copyIcs,
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: [
            Tab(icon: const Icon(Icons.view_kanban_outlined), text: l10n.tr('crmTabPipeline')),
            Tab(icon: const Icon(Icons.calendar_month_outlined), text: l10n.tr('crmTabCalendar')),
          ],
        ),
      ),
      floatingActionButton: canAddLeads
          ? FloatingActionButton.extended(
              onPressed: _showAddLeadDialog,
              icon: const Icon(Icons.person_add_outlined),
              label: Text(l10n.tr('crmAddLead')),
            )
          : null,
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(l10n.tr('all')),
                      selected: _stageFilter == null,
                      onSelected: (_) => setState(() => _stageFilter = null),
                    ),
                    const SizedBox(width: 6),
                    for (final s in _stages) ...[
                      ChoiceChip(
                        label: Text(_stageLabel(l10n, s)),
                        selected: _stageFilter == s,
                        onSelected: (_) => setState(() => _stageFilter = _stageFilter == s ? null : s),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: leadsAsync.when(
                  data: (leads) {
                    final filtered = _stageFilter == null
                        ? leads
                        : leads.where((l) => l.stage == _stageFilter).toList();
                    if (filtered.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            l10n.tr(canAddLeads ? 'noResults' : 'crmAgentsOnly'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () async => ref.invalidate(crmLeadsProvider),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final lead = filtered[idx];
                          final color = _stageColor(lead.stage);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          lead.contactName,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _stageLabel(l10n, lead.stage),
                                          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (lead.propertyName != null && lead.propertySlug != null) ...[
                                    const SizedBox(height: 4),
                                    InkWell(
                                      onTap: () => context.push('/property/${lead.propertySlug}'),
                                      child: Text(
                                        lead.propertyName!,
                                        style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w600, fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                  if (lead.budget != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      CurrencyFormatter.format(lead.budget!.toDouble(), settings.currency, customRates: rates),
                                      style: const TextStyle(color: Color(0xFF059669), fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                  if (lead.contactPhone.isNotEmpty)
                                    Text(lead.contactPhone, style: Theme.of(context).textTheme.bodySmall),
                                  if (lead.notes.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(lead.notes, style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: DropdownButton<String>(
                                          value: _stages.contains(lead.stage) ? lead.stage : 'new',
                                          isExpanded: true,
                                          isDense: true,
                                          items: _stages
                                              .map((s) => DropdownMenuItem(value: s, child: Text(_stageLabel(l10n, s))))
                                              .toList(),
                                          onChanged: (next) async {
                                            if (next == null || next == lead.stage) return;
                                            await ref.read(growthRepositoryProvider).updateCrmLeadStage(lead.id, next);
                                            ref.invalidate(crmLeadsProvider);
                                          },
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: l10n.tr('delete'),
                                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                        onPressed: () async {
                                          await ref.read(growthRepositoryProvider).deleteCrmLead(lead.id);
                                          ref.invalidate(crmLeadsProvider);
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text(e.toString())),
                ),
              ),
            ],
          ),
          calAsync.when(
            data: (events) {
              if (events.isEmpty) {
                return Center(child: Text(l10n.tr('crmCalendarEmpty')));
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                itemCount: events.length,
                itemBuilder: (_, idx) {
                  final ev = events[idx];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE0E7FF),
                        child: Icon(Icons.event, color: AppTheme.navy),
                      ),
                      title: Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${ev.date} · ${ev.timeLabel}\n${ev.counterpartyName} (${ev.source} · ${ev.status})'),
                      isThreeLine: true,
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(e.toString())),
          ),
        ],
      ),
    );
  }
}
