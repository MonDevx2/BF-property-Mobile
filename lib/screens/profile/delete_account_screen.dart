import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _passwordCtrl = TextEditingController();
  String? _error;
  bool _deleting = false;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_passwordCtrl.text.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).deleteAccount(_passwordCtrl.text);
      messenger.showSnackBar(SnackBar(content: Text(l10n.tr('deleteAccountDone'))));
      if (mounted) context.go('/home');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = switch (e.statusCode) {
          400 => l10n.tr('deleteAccountWrongPassword'),
          403 => l10n.tr('deleteAccountStaff'),
          409 => l10n.tr('deleteAccountLastAdmin'),
          _ => e.message,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final heading = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('deleteAccountLink'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l10n.tr('deleteAccountTitle'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text(l10n.tr('deleteAccountGoneTitle'), style: heading),
          const SizedBox(height: 4),
          Text(l10n.tr('deleteAccountGone')),
          const SizedBox(height: 16),
          Text(l10n.tr('deleteAccountKeptTitle'), style: heading),
          const SizedBox(height: 4),
          Text(l10n.tr('deleteAccountKept')),
          const SizedBox(height: 24),
          Text(
            '${ref.watch(authProvider).value?.email ?? ''} · ${l10n.tr('deleteAccountFinal')}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordCtrl,
            obscureText: true,
            enabled: !_deleting,
            decoration: InputDecoration(labelText: l10n.tr('deleteAccountPassword'), errorText: _error),
            onSubmitted: (_) => _delete(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: _deleting ? null : _delete,
            child: Text(l10n.tr('deleteAccountBtn')),
          ),
        ],
      ),
    );
  }
}
