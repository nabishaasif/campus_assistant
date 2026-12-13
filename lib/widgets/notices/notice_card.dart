import 'package:flutter/material.dart';

import '../../models/notice.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/common.dart';

/// One notice in the list: category, badges, title, a short preview.
class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.notice, this.onTap, this.now});

  final Notice notice;
  final VoidCallback? onTap;

  /// Injected by tests so "x min ago" is stable.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final n = notice;
    final category = n.categoryType;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (n.pinned)
                    const StatusBadge(
                      label: 'Pinned',
                      tone: StatusTone.warning,
                      icon: Icons.push_pin_outlined,
                    ),
                  StatusBadge(
                    label: category.label,
                    tone: category.tone,
                    icon: category.icon,
                  ),
                  if (n.isOfficial)
                    const StatusBadge(
                      label: 'Official',
                      tone: StatusTone.info,
                      icon: Icons.verified_outlined,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              Text(n.title, style: context.textStyles.titleMedium),
              const SizedBox(height: 6),
              Text(
                n.body,
                style: context.textStyles.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (n.isEvent && (n.eventDate != null || n.venue != null)) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(
                      Icons.event_outlined,
                      size: 16,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        eventLine(n),
                        style: context.textStyles.labelLarge?.copyWith(
                          color: context.colors.primary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${n.authorLabel} • ${timeAgo(n.createdAt, now: now)}',
                style: context.textStyles.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Fri 14 Dec, 3:00 PM · Auditorium"
String eventLine(Notice n) {
  final parts = <String>[];
  final d = n.eventDate;
  if (d != null) {
    parts.add(
      '${weekdayShort(d.weekday)} ${d.day}/${d.month}, '
      '${formatClock(d.hour * 60 + d.minute)}',
    );
  }
  if (n.venue != null) parts.add(n.venue!);
  return parts.join(' · ');
}
