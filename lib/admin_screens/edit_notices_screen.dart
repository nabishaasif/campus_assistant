import 'package:flutter/material.dart';

import '../models/notice.dart';
import '../navigation/app_navigation.dart';
import '../services/notice_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common/common.dart';

/// Admin: publish official notices, pin or unpin, and remove any notice.
class EditNoticesScreen extends StatefulWidget {
  const EditNoticesScreen({super.key, this.service});

  final NoticeService? service;

  @override
  State<EditNoticesScreen> createState() => _EditNoticesScreenState();
}

class _EditNoticesScreenState extends State<EditNoticesScreen> {
  late final NoticeService _service = widget.service ?? NoticeService();
  late final Stream<List<Notice>> _stream = _service.watch();

  Future<void> _togglePin(Notice n) async {
    try {
      await _service.setPinned(n.id, !n.pinned);
    } catch (error) {
      _message('Could not update the notice: $error');
    }
  }

  Future<void> _remove(Notice n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove notice?'),
        content: Text('Remove "${n.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(n.id);
      _message('Notice removed.');
    } catch (error) {
      _message('Could not remove notice: $error');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Notices')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context).pushNamed(AppRoutes.createNotice),
        icon: const Icon(Icons.add),
        label: const Text('Publish notice'),
      ),
      body: StreamBuilder<List<Notice>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorState(
              title: 'Could not load notices',
              error: snapshot.error,
            );
          }
          if (!snapshot.hasData) {
            return const LoadingSkeleton(itemCount: 5, itemHeight: 80);
          }
          final official = snapshot.data!.where((n) => n.isOfficial).toList();
          final student = snapshot.data!.where((n) => !n.isOfficial).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.sm,
              AppSpacing.margin,
              96,
            ),
            children: [
              const SectionHeader(title: 'Official notices'),
              if (official.isEmpty)
                const EmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'No official notices yet',
                  message: 'Use "Publish notice" to post the first one.',
                  compact: true,
                )
              else
                for (final n in official) _tile(n, canPin: true),
              const SectionHeader(title: 'Student announcements'),
              if (student.isEmpty)
                const EmptyState(
                  icon: Icons.groups_outlined,
                  title: 'No student announcements',
                  compact: true,
                )
              else
                for (final n in student) _tile(n, canPin: false),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(Notice n, {required bool canPin}) {
    final category = n.categoryType;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      child: ListTile(
        title: Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: category.label,
                tone: category.tone,
                dense: true,
              ),
              Text(
                '${n.authorLabel} • ${timeAgo(n.createdAt)}',
                style: context.textStyles.bodySmall,
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canPin)
              IconButton(
                tooltip: n.pinned ? 'Unpin' : 'Pin to top',
                icon: Icon(n.pinned ? Icons.push_pin : Icons.push_pin_outlined),
                onPressed: () => _togglePin(n),
              ),
            IconButton(
              tooltip: 'Remove notice',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _remove(n),
            ),
          ],
        ),
      ),
    );
  }
}
