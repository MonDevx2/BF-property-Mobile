import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../models/engagement_models.dart';
import '../../models/growth_models.dart';
import '../../providers/core_providers.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _reloadTick = 0;

  void _refresh() => setState(() => _reloadTick++);

  Future<void> _editBankRate(BankInterestRate bank) async {
    final promoCtrl = TextEditingController(text: bank.promoRate3y.toString());
    final effCtrl = TextEditingController(text: bank.effectiveRate.toString());
    final mrrCtrl = TextEditingController(text: bank.mrrRate.toString());
    final ltvCtrl = TextEditingController(text: bank.maxLtvPercent.toString());
    final termCtrl = TextEditingController(text: bank.maxTermYears.toString());
    final noteThCtrl = TextEditingController(text: bank.noteTh);
    final noteEnCtrl = TextEditingController(text: bank.noteEn);
    final repo = ref.read(adminRepositoryProvider);

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${bank.code} — ${bank.nameTh}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: promoCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '3Y Promo (%)')),
              TextField(controller: effCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Long-Term (%)')),
              TextField(controller: mrrCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'MRR (%)')),
              TextField(controller: ltvCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max LTV (%)')),
              TextField(controller: termCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Term (yrs)')),
              TextField(controller: noteThCtrl, decoration: const InputDecoration(labelText: 'Note (TH)')),
              TextField(controller: noteEnCtrl, decoration: const InputDecoration(labelText: 'Note (EN)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (save == true) {
      await repo.updateBankRate(bank.id, {
        'code': bank.code,
        'name_th': bank.nameTh,
        'name_en': bank.nameEn,
        'brand_color': bank.brandColor,
        'promo_rate_3y': double.tryParse(promoCtrl.text.trim()) ?? bank.promoRate3y,
        'effective_rate': double.tryParse(effCtrl.text.trim()) ?? bank.effectiveRate,
        'mrr_rate': double.tryParse(mrrCtrl.text.trim()) ?? bank.mrrRate,
        'max_ltv_percent': int.tryParse(ltvCtrl.text.trim()) ?? bank.maxLtvPercent,
        'max_term_years': int.tryParse(termCtrl.text.trim()) ?? bank.maxTermYears,
        'note_th': noteThCtrl.text.trim(),
        'note_en': noteEnCtrl.text.trim(),
        'is_active': bank.isActive,
        'sort_order': bank.sortOrder,
      });
      _refresh();
    }
    promoCtrl.dispose();
    effCtrl.dispose();
    mrrCtrl.dispose();
    ltvCtrl.dispose();
    termCtrl.dispose();
    noteThCtrl.dispose();
    noteEnCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(adminRepositoryProvider);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tr('adminPanel')),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              const Tab(text: 'Overview'),
              const Tab(text: 'Properties'),
              const Tab(text: 'Reports'),
              const Tab(text: 'Users'),
              Tab(text: l10n.tr('bankRates')),
            ],
          ),
        ),
        body: TabBarView(
          key: ValueKey(_reloadTick),
          children: [
            FutureBuilder<AdminOverviewModel>(
              future: repo.overview(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final ov = snap.data!;
                final tiles = [
                  ('Users', '${ov.totalUsers} (${ov.verifiedUsers} verified)'),
                  ('Listings', '${ov.totalProperties}'),
                  ('Sale / Rent', '${ov.saleProperties} / ${ov.rentProperties}'),
                  ('Verified', '${ov.verifiedProperties}'),
                  ('Open Reports', '${ov.openReports}'),
                  ('Pending Viewings', '${ov.pendingAppointments}'),
                ];
                return GridView.count(
                  padding: const EdgeInsets.all(16),
                  crossAxisCount: 2,
                  childAspectRatio: 1.6,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: tiles
                      .map((t) => Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(t.$1, style: Theme.of(context).textTheme.bodySmall),
                                  const SizedBox(height: 4),
                                  Text(t.$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ))
                      .toList(),
                );
              },
            ),
            FutureBuilder<List<AdminPropertyModel>>(
              future: repo.listProperties(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!;
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final p = items[i];
                    return ListTile(
                      title: Text(p.name),
                      subtitle: Text('${p.listingIntent} • ${p.province} • Reports: ${p.openReports}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: p.isVerified,
                            onChanged: (v) async {
                              await repo.verifyProperty(p.id, v);
                              _refresh();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () async {
                              await repo.deleteProperty(p.id);
                              _refresh();
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            FutureBuilder<List<AdminReportModel>>(
              future: repo.listReports(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!;
                if (items.isEmpty) return Center(child: Text(l10n.tr('noResults')));
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final r = items[i];
                    return ListTile(
                      title: Text(r.propertyName),
                      subtitle: Text('${r.reason} (${r.status})\n${r.details}'),
                      isThreeLine: true,
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          TextButton(
                            onPressed: () async {
                              await repo.updateReport(r.id, 'resolved');
                              _refresh();
                            },
                            child: const Text('Resolve'),
                          ),
                          TextButton(
                            onPressed: () async {
                              await repo.updateReport(r.id, 'dismissed');
                              _refresh();
                            },
                            child: const Text('Dismiss'),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            FutureBuilder<List<AdminUserModel>>(
              future: repo.listUsers(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!;
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final u = items[i];
                    return ListTile(
                      title: Text(u.displayName),
                      subtitle: Text('${u.email} • ${u.listingCount} listings'),
                      trailing: Chip(label: Text(l10n.roleLabel(u.role))),
                    );
                  },
                );
              },
            ),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: repo.listBankRates(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!.map(BankInterestRate.fromJson).toList();
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final b = items[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(b.brandColorValue),
                        child: Text(
                          b.code.length > 3 ? b.code.substring(0, 3) : b.code,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text('${b.code} · ${b.nameTh}'),
                      subtitle: Text(
                        '3Y ${b.promoRate3y.toStringAsFixed(2)}% · '
                        'Long ${b.effectiveRate.toStringAsFixed(2)}% · '
                        'MRR ${b.mrrRate.toStringAsFixed(3)}% · '
                        'LTV ${b.maxLtvPercent}%',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: b.isActive,
                            onChanged: (v) async {
                              await repo.updateBankRate(b.id, {
                                'code': b.code,
                                'name_th': b.nameTh,
                                'name_en': b.nameEn,
                                'brand_color': b.brandColor,
                                'mrr_rate': b.mrrRate,
                                'promo_rate_3y': b.promoRate3y,
                                'effective_rate': b.effectiveRate,
                                'max_ltv_percent': b.maxLtvPercent,
                                'max_term_years': b.maxTermYears,
                                'note_th': b.noteTh,
                                'note_en': b.noteEn,
                                'is_active': v,
                                'sort_order': b.sortOrder,
                              });
                              _refresh();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editBankRate(b),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
