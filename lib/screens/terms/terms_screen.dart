import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      (
        '1. Platform Usage',
        'By creating an account or using BF-property, you agree to provide accurate property and contact information.',
      ),
      (
        '2. Local Account Security',
        'Accounts are registered and stored directly in BF-property’s PostgreSQL database using Argon2id password hashing and rotating JWT refresh tokens.',
      ),
      (
        '3. Listings & Photos',
        'Publishers confirm they own or hold permission to upload property details and photographs.',
      ),
      (
        '4. Inquiries & Privacy',
        'Contact inquiries are shared only with the respective listing owner.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('terms'))),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(items[i].$1, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(items[i].$2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
