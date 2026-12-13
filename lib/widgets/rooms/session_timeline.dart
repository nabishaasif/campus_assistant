import 'package:flutter/material.dart';

import '../../models/class_session.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/empty_state.dart';
import '../common/status_badge.dart';

/// A day's classes in a room as a vertical timeline. The class running at
/// [highlightMinute] (if any) is shown in the accent colour.
class SessionTimeline extends StatelessWidget {
  const SessionTimeline({
    super.key,
    required this.sessions,
    this.highlightMinute,
  });

  /// Sessions of one day, in any order.
  final List<ClassSession> sessions;
  final int? highlightMinute;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return const EmptyState(
        icon: Icons.event_available_outlined,
        title: 'Nothing scheduled',
        message: 'This room is free all day.',
        compact: true,
      );
    }
    final sorted = [...sessions]
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

    return Column(
      children: [
        for (var i = 0; i < sorted.length; i++)
          _Row(
            session: sorted[i],
            isLast: i == sorted.length - 1,
            isNow:
                highlightMinute != null &&
                sorted[i].isOngoingAt(highlightMinute!),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.session,
    required this.isLast,
    required this.isNow,
  });

  final ClassSession session;
  final bool isLast;
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final accent = isNow
        ? context.campus.danger.onContainer
        : context.colors.outline;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 76,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                formatClock(session.startMinute),
                style: AppTheme.mono.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: context.colors.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (session.isBooking) ...[
                    const StatusBadge(
                      label: 'Booked',
                      tone: StatusTone.danger,
                      dense: true,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.purpose ?? session.courseName,
                      style: context.textStyles.titleSmall?.copyWith(
                        color: isNow ? accent : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatClock(session.startMinute)} to '
                      '${formatClock(session.endMinute)} · '
                      'by ${session.teacher}',
                      style: context.textStyles.bodySmall,
                    ),
                  ] else ...[
                    Text(
                      '${session.courseCode}  ${session.courseName}',
                      style: context.textStyles.titleSmall?.copyWith(
                        color: isNow ? accent : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${session.teacher} · ${session.section} · '
                      '${formatClock(session.startMinute)} to '
                      '${formatClock(session.endMinute)}',
                      style: context.textStyles.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
