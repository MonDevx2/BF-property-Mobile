import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _birthdayCtrl;
  int? _gender;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).value;
    _nameCtrl = TextEditingController(text: user?.displayName ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
    _birthdayCtrl = TextEditingController(text: user?.birthday ?? '');
    _gender = user?.gender;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _birthdayCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(authProvider.notifier).uploadAvatar(file.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authProvider.notifier).updateProfile(
            displayName: _nameCtrl.text,
            phone: _phoneCtrl.text,
            gender: _gender,
            birthday: _birthdayCtrl.text,
          );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('editProfile'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundImage: user?.photoUrl != null
                          ? NetworkImage(AppConfig.resolveImageUrl(user!.photoUrl))
                          : null,
                      child: user?.photoUrl == null
                          ? const Icon(Icons.person, size: 42)
                          : null,
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(l10n.tr('uploadAvatar')),
                      onPressed: _saving ? null : _pickAvatar,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: l10n.tr('displayName')),
                validator: (v) => Validators.requiredText(v, label: 'Name', minLength: 2),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l10n.tr('phone')),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _gender,
                decoration: InputDecoration(labelText: l10n.tr('gender')),
                items: const [
                  DropdownMenuItem(value: null, child: Text('-')),
                  DropdownMenuItem(value: 1, child: Text('Female')),
                  DropdownMenuItem(value: 2, child: Text('Male')),
                  DropdownMenuItem(value: 3, child: Text('LGBTQ+')),
                ],
                onChanged: (v) => setState(() => _gender = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _birthdayCtrl,
                decoration: InputDecoration(
                  labelText: '${l10n.tr('birthday')} (YYYY-MM-DD)',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l10n.tr('save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
