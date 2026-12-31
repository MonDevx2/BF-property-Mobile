import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  /// Where to continue after signing up, instead of the home screen.
  final String? next;

  const SignUpScreen({super.key, this.next});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).register(
          _nameCtrl.text,
          _emailCtrl.text,
          _passCtrl.text,
        );
    final authState = ref.read(authProvider);
    if (!mounted) return;
    if (authState.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authState.error.toString())),
      );
      return;
    }
    if (authState.value != null) {
      final next = widget.next;
      if (next == null) {
        context.go('/home');
      } else {
        context.pushReplacement(next);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loading = ref.watch(authProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('signUp'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.tr('displayName'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (v) => Validators.requiredText(v, label: 'Name', minLength: 2),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: l10n.tr('email'),
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.tr('password'),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (v) => Validators.password(v, minLength: 8),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.tr('confirmPassword'),
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
                  ),
                  validator: (v) =>
                      v != _passCtrl.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: loading ? null : _submit,
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(l10n.tr('signUp')),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => context.push('/terms'),
                  child: Text(l10n.tr('terms')),
                ),
                TextButton(
                  onPressed: () =>
                      launchUrl(Uri.parse(AppConfig.privacyUrl), mode: LaunchMode.externalApplication),
                  child: Text(l10n.tr('privacy')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
