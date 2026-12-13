import 'package:flutter/material.dart';

import '../../models/map_pin.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/status_badge.dart';
import 'pin_style.dart';

enum PinAction { edit, delete, report }

/// Details of one pin. Owners get Edit and Delete; everyone else gets
/// Report. Returns the chosen action, or null when dismissed.
Future<PinAction?> showPinDetailSheet(
  BuildContext context,
  MapPin pin, {
  required bool isOwner,
  DateTime? now,
}) {
  return showModalBottomSheet<PinAction>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final theme = sheetContext;
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pin.title, style: theme.textStyles.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                StatusBadge(
                  label: pin.category.label,
                  tone: pin.category.tone,
                  icon: pin.category.icon,
                ),
                StatusBadge(
                  label: pin.isPublic ? 'Public' : 'Private',
                  tone: pin.isPublic ? StatusTone.info : StatusTone.neutral,
                  icon: pin.isPublic ? Icons.public : Icons.lock_outline,
                ),
              ],
            ),
            if (pin.note.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(pin.note, style: theme.textStyles.bodyMedium),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pinned by ${isOwner ? 'you' : pin.ownerName} · '
              '${timeAgo(pin.createdAt, now: now)}',
              style: theme.textStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            if (isOwner)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          Navigator.pop(sheetContext, PinAction.edit),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          Navigator.pop(sheetContext, PinAction.delete),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  ),
                ],
              )
            else
              TextButton.icon(
                onPressed: () => Navigator.pop(sheetContext, PinAction.report),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Report this pin'),
              ),
          ],
        ),
      );
    },
  );
}
