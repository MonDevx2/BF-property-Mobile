import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../models/engagement_models.dart';
import '../../providers/core_providers.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _reloadTick = 0;

  void _refresh() => setState(() => _reloadTick++);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(adminRepositoryProvider);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tr('adminPanel')),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Properties'),
              Tab(text: 'Reports'),
              Tab(text: 'Users'),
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
                      trailing: Chip(label: Text(u.role)),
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
