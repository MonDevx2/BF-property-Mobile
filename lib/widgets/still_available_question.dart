import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../models/property_model.dart';

/// Asks the owner whether an old listing still stands. Without an answer the server hides it.
class StillAvailableQuestion extends StatelessWidget {
  final PropertyModel property;
  final VoidCallback onYes;
  final VoidCallback onNo;

  const StillAvailableQuestion({
    super.key,
    required this.property,
    required this.onYes,
    required this.onNo,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr(property.status == 4 ? 'stillAvailableHidden' : 'stillAvailableAsk'),
            style: TextStyle(color: scheme.onSecondaryContainer, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(onPressed: onYes, child: Text(l10n.tr('stillAvailableYes'))),
              OutlinedButton(onPressed: onNo, child: Text(l10n.tr('stillAvailableNo'))),
            ],
          ),
        ],
      ),
    );
  }
}
