import 'package:flutter/material.dart';

import '../../models/notice.dart';
import '../../navigation/app_navigation.dart';
import '../../services/notice_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/common.dart';
import '../../widgets/notices/notice_card.dart';
import '../../widgets/student_profile_scope.dart';

/// A full notice. Event notices show the date and a "Show on map" button.
class NoticeDetailScreen extends StatelessWidget {
  const NoticeDetailScreen({super.key, required this.notice, this.service});

  final Notice notice;
  final NoticeService? service;

  @override
  Widget build(BuildContext context) {
    final n = notice;
    final category = n.categoryType;
    final profile = StudentProfileScope.of(context);
    final isOwner =
        profile != null && n.authorUid != null && n.authorUid == profile.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notice'),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Delete my post',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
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
              if (n.pinned)
                const StatusBadge(
                  label: 'Pinned',
                  tone: StatusTone.warning,
                  icon: Icons.push_pin_outlined,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(n.title, style: context.textStyles.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${n.authorLabel} • ${timeAgo(n.createdAt)}',
            style: context.textStyles.bodySmall,
          ),
          if (n.isEvent && (n.eventDate != null || n.venue != null)) ...[
            const SizedBox(height: AppSpacing.md),
            InfoCard(
              icon: Icons.event_outlined,
              title: eventLine(n),
              subtitle: n.venueId == null
                  ? null
                  : 'Tap below to see it on the map',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          SelectableText(n.body, style: context.textStyles.bodyLarge),
          if (n.venueId != null) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context)
                      .pushNamed(AppRoutes.map, arguments: n.venueId),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Show on map'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your post?'),
        content: const Text('Everyone will stop seeing it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await (service ?? NoticeService()).delete(notice.id);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Post deleted.')));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not delete the post: $error')),
      );
    }
  }
}
