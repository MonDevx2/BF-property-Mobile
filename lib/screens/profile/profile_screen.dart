import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/open_website.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/hotel_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _verifyEmailFlow(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final email = ref.read(authProvider).value?.email ?? '';
    final String? devToken;
    try {
      devToken = await ref.read(authRepositoryProvider).requestEmailVerification();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
      return;
    }
    if (!context.mounted) return;
    // Only a development server answers with the token itself. Everyone else gets a link by mail.
    if (devToken == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.fill('verifyLinkSent', {'email': email}))));
      return;
    }
    final ctrl = TextEditingController(text: devToken);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('verifyEmail')),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Token')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.tr('confirm'))),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await ref.read(authRepositoryProvider).verifyEmail(ctrl.text.trim());
      ref.invalidate(authProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.tr('emailVerified'))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('profile')),
        actions: [
          if (user != null)
            IconButton(
              tooltip: l10n.tr('signOut'),
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/home');
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.person_outline, size: 52),
                    const SizedBox(height: 10),
                    Text(l10n.tr('signIn')),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => context.push('/signin'),
                            child: Text(l10n.tr('signIn')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => context.push('/signup'),
                            child: Text(l10n.tr('signUp')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundImage: user.photoUrl != null
                          ? NetworkImage(AppConfig.resolveImageUrl(user.photoUrl))
                          : null,
                      child: user.photoUrl == null
                          ? Text(
                              user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : 'U',
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.displayName,
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  user.isEmailVerified ? l10n.tr('emailVerified') : l10n.tr('emailUnverified'),
                                  style: const TextStyle(fontSize: 10, color: Colors.white),
                                ),
                                backgroundColor: user.isEmailVerified ? const Color(0xFF059669) : const Color(0xFFD97706),
                              ),
                            ],
                          ),
                          Text(user.email, style: Theme.of(context).textTheme.bodySmall),
                          Text(l10n.roleLabel(user.role), style: Theme.of(context).textTheme.bodySmall),
                          if (!user.isEmailVerified)
                            TextButton(
                              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
                              onPressed: () => _verifyEmailFlow(context, ref),
                              child: Text(l10n.tr('verifyEmail')),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                if (user != null) ...[
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(l10n.tr('editProfile')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/edit-profile'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: Text(l10n.tr('changePassword')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/change-password'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(l10n.tr('chat')),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if ((ref.watch(chatRoomsProvider).value?.totalUnread ?? 0) > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${ref.watch(chatRoomsProvider).value!.totalUnread}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => context.push('/chat'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.forum_outlined),
                    title: Text(l10n.tr('inquiries')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/inquiries'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.work_outline),
                    title: Text(l10n.tr('agentCrm')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/crm'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.bookmark_outline),
                    title: Text(l10n.tr('savedSearches')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/saved-searches'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: Text(l10n.tr('notifications')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/notifications'),
                  ),
                  const Divider(height: 1),
                  if (ref.watch(hotelsEnabledProvider).value ?? false) ...[
                    ListTile(
                      leading: const Icon(Icons.hotel_outlined),
                      title: Text(l10n.tr('navHotelBookings')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/hotel-bookings'),
                    ),
                    const Divider(height: 1),
                  ],
                  ListTile(
                    leading: const Icon(Icons.home_work_outlined),
                    title: Text(l10n.tr('myListings')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/my-listings'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.key_outlined),
                    title: Text(l10n.tr('myRentals')),
                    trailing: const Icon(Icons.open_in_new, size: 20),
                    onTap: () => openWebsite('/rentals'),
                  ),
                  if (user.isAdmin) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings_outlined, color: Color(0xFF0F766E)),
                      title: Text(l10n.tr('adminPanel'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/admin'),
                    ),
                  ],
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.compare_arrows),
                  title: Text(l10n.tr('compare')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/compare'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(l10n.tr('settings')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: Text(l10n.tr('contact')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/contact'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(l10n.tr('terms')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/terms'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
