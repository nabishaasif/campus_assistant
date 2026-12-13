import 'package:flutter/material.dart';

import '../../models/cafe_location.dart';
import '../../models/cafe_order.dart';
import '../../models/notice.dart';
import '../../models/order_status.dart';
import '../../theme/app_theme.dart';
import '../../widgets/canteen/order_style.dart';
import '../common/common.dart';

/// A red banner for the newest urgent notice.
class UrgentNoticeBanner extends StatelessWidget {
  const UrgentNoticeBanner({super.key, required this.notice, this.onTap});

  final Notice notice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tone = context.campus.tone(StatusTone.danger);
    return Material(
      color: tone.container,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: tone.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(Icons.priority_high, color: tone.onContainer),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'URGENT',
                      style: context.textStyles.labelSmall?.copyWith(
                        color: tone.onContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      notice.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleSmall?.copyWith(
                        color: tone.onContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: tone.onContainer),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows the student's newest order that is not collected yet.
class ActiveOrderCard extends StatelessWidget {
  const ActiveOrderCard({super.key, required this.receipt, this.onTap});

  final CafeReceipt receipt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final status = receipt.status;
    final cafe = receipt.cafe?.displayName;
    return InfoCard(
      icon: status.icon,
      tone: status.tone,
      title: status == OrderStatus.ready
          ? 'Your order is ready!'
          : 'Order ${receipt.token.toUpperCase()}',
      subtitle: [status.label, if (cafe != null) cafe].join(' · '),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// A cafe with an open/closed badge, for the "Cafes today" row.
class CafeOpenTile extends StatelessWidget {
  const CafeOpenTile({
    super.key,
    required this.cafe,
    required this.now,
    this.onTap,
  });

  final CafeLocation cafe;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final open = cafe.isOpenAt(now);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.restaurant, color: context.colors.primary),
              const SizedBox(height: 4),
              Text(
                cafe.displayName,
                style: context.textStyles.labelLarge,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              StatusBadge(
                label: open ? 'Open' : 'Closed',
                tone: open ? StatusTone.success : StatusTone.neutral,
                dense: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastel accent for a quick action's icon chip.
enum QuickActionAccent {
  purple(Color(0xFF6A3EA1)),
  blue(Color(0xFF1565C0)),
  pink(Color(0xFFC2185B));

  const QuickActionAccent(this.color);
  final Color color;
}

/// One card in the 2-column "Quick Actions" grid: a small rounded icon chip,
/// a bold title and a one-line grey subtitle.
class QuickActionCard extends StatelessWidget {
  const QuickActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final QuickActionAccent accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = accent.color;
    final chipColor = base.withValues(alpha: dark ? 0.24 : 0.10);
    final iconColor = dark ? Color.lerp(base, Colors.white, 0.5)! : base;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: context.campus.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: context.campus.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
