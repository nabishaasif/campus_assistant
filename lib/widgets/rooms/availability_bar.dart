import 'package:flutter/material.dart';

import '../../models/room_status.dart';
import '../../theme/app_theme.dart';
import 'room_status_style.dart';

/// A coloured bar that splits a building's rooms by state, with a legend
/// and a headline such as "12 of 34 rooms free now".
class AvailabilityBar extends StatelessWidget {
  const AvailabilityBar({super.key, required this.counts, this.atLabel});

  /// How many rooms are in each state (see countStates).
  final Map<RoomState, int> counts;

  /// Shown after the headline when checking a time other than now.
  final String? atLabel;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final free = counts[RoomState.free] ?? 0;
    final soon = counts[RoomState.startingSoon] ?? 0;
    final when = atLabel ?? 'now';
    final headline = total == 0
        ? 'No rooms listed'
        : (counts[RoomState.closed] ?? 0) == total
        ? 'Campus is closed $when'
        : '${free + soon} of $total rooms free $when';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(headline, style: context.textStyles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (total > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (final state in RoomState.values)
                    if ((counts[state] ?? 0) > 0)
                      Expanded(
                        flex: counts[state]!,
                        child: ColoredBox(
                          color: context.campus.tone(state.tone).onContainer,
                        ),
                      ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: 4,
          children: [
            for (final state in RoomState.values)
              if ((counts[state] ?? 0) > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: context.campus.tone(state.tone).onContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${counts[state]} ${state == RoomState.inClass ? 'occupied' : state.label.toLowerCase()}',
                      style: context.textStyles.bodySmall,
                    ),
                  ],
                ),
          ],
        ),
      ],
    );
  }
}
