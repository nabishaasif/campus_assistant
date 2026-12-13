import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// A small pill that shows a status: a coloured dot and a short label.
///
/// The colours come from the theme ([CampusColors.tone]), so the same badge
/// reads well in light and dark mode.
///
/// ```dart
/// StatusBadge(label: 'Free', tone: StatusTone.success)
/// StatusBadge(label: 'In class', tone: StatusTone.danger, icon: Icons.school)
/// ```
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.dense = false,
  });

  final String label;
  final StatusTone tone;

  /// Shown instead of the dot when given.
  final IconData? icon;

  /// Smaller padding and text, for tight places such as room tiles.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final colors = context.campus.tone(tone);
    final textStyle =
        (dense ? context.textStyles.labelSmall : context.textStyles.labelMedium)
            ?.copyWith(color: colors.onContainer, fontWeight: FontWeight.w700);
    final markSize = dense ? 6.0 : 8.0;

    return Semantics(
      label: 'Status: $label',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? AppSpacing.sm : 10,
          vertical: dense ? 2 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.container,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Icon(icon, size: dense ? 12 : 14, color: colors.onContainer)
            else
              Container(
                width: markSize,
                height: markSize,
                decoration: BoxDecoration(
                  color: colors.onContainer,
                  shape: BoxShape.circle,
                ),
              ),
            SizedBox(width: dense ? AppSpacing.xs : 6),
            Text(label, style: textStyle),
          ],
        ),
      ),
    );
  }
}
