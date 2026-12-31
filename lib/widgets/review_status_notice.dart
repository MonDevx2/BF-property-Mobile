import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../models/property_model.dart';

/// Tells the owner that a listing is not public yet, and what to fix if it was sent back.
class ReviewStatusNotice extends StatelessWidget {
  final PropertyModel property;

  const ReviewStatusNotice({super.key, required this.property});

  @override
  Widget build(BuildContext context) {
    if (!property.isPendingReview && !property.needsChanges) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rejected = property.needsChanges;
    final background = rejected ? scheme.errorContainer : scheme.secondaryContainer;
    final foreground = rejected ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    final note = property.reviewNote?.trim() ?? '';
    final detail = !rejected
        ? l10n.tr('reviewPendingHint')
        : note.isEmpty
            ? null
            : '${l10n.tr('reviewNoteLabel')}: $note';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr(rejected ? 'reviewRejected' : 'reviewPending'),
            style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
          ),
          if (detail != null) ...[
            const SizedBox(height: 2),
            Text(detail, style: TextStyle(color: foreground, fontSize: 12.5)),
          ],
        ],
      ),
    );
  }
}
