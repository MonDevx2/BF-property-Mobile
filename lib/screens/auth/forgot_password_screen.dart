import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../providers/core_providers.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  /// Only a development server answers with the token itself. Everyone else gets a link by mail.
  bool _hasToken = false;
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestToken() async {
    final err = Validators.email(_emailCtrl.text);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    setState(() => _busy = true);
    try {
      final token =
          await ref.read(authRepositoryProvider).forgotPassword(_emailCtrl.text);
      if (!mounted) return;
      _tokenCtrl.text = token ?? '';
      setState(() {
        _hasToken = token != null;
        _sent = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final passErr = Validators.password(_newPassCtrl.text, minLength: 8);
    if (passErr != null || _tokenCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(passErr ?? 'Reset token is required')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            token: _tokenCtrl.text,
            newPassword: _newPassCtrl.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset successfully')),
      );
      context.go('/signin');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('resetPassword'))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_sent) ...[
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: l10n.tr('email')),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _requestToken,
                child: Text(l10n.tr('confirm')),
              ),
            ] else if (!_hasToken) ...[
              const Icon(Icons.mark_email_read_outlined, size: 52),
              const SizedBox(height: 14),
              Text(l10n.tr('resetLinkSent'), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go('/signin'),
                child: Text(l10n.tr('backToSignIn')),
              ),
            ] else ...[
              TextField(
                controller: _tokenCtrl,
                decoration: const InputDecoration(labelText: 'Reset Token'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _newPassCtrl,
                obscureText: true,
                decoration: InputDecoration(labelText: l10n.tr('newPassword')),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _resetPassword,
                child: Text(l10n.tr('save')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
