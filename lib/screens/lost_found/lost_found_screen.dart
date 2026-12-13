import 'package:flutter/material.dart';

import '../../models/lost_found_item.dart';
import '../../navigation/app_navigation.dart';
import '../../services/lost_found_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/common.dart';
import '../../widgets/lost_found/lost_found_photo.dart';
import '../../widgets/student_profile_scope.dart';

/// Lost and found board: report what you lost or found, and mark it
/// resolved when it is back with its owner.
class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key, this.service, this.clock});

  final LostFoundService? service;
  final DateTime Function()? clock;

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  late final LostFoundService _service = widget.service ?? LostFoundService();
  late final Stream<List<LostFoundItem>> _stream = _service.watch();

  LostFoundKind? _kind;
  String _query = '';
  bool _showResolved = false;

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 0,
      showBackButton: true,
      floatingActionButton: profile?.role == 'student'
          ? FloatingActionButton.extended(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.reportLostFound),
              icon: const Icon(Icons.add),
              label: const Text('Report'),
            )
          : null,
      child: StreamBuilder<List<LostFoundItem>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorState(
              title: 'Could not load reports',
              error: snap.error,
            );
          }
          if (!snap.hasData) {
            return const LoadingSkeleton(itemCount: 4, itemHeight: 100);
          }
          final items = visibleLostFound(
            snap.data!,
            kind: _kind,
            query: _query,
            includeResolved: _showResolved,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              0,
              AppSpacing.margin,
              96,
            ),
            children: [
              const PageHeader(
                title: 'Lost & Found',
                subtitle: 'Help items find their way back to their owners',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppSearchField(
                hintText: 'Search items or places',
                onChanged: (text) => setState(() => _query = text),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilterChipBar<LostFoundKind?>(
                padding: EdgeInsets.zero,
                options: const [
                  FilterOption(value: null, label: 'All'),
                  FilterOption(value: LostFoundKind.lost, label: 'Lost'),
                  FilterOption(value: LostFoundKind.found, label: 'Found'),
                ],
                selected: _kind,
                onSelected: (v) => setState(() => _kind = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Show resolved'),
                value: _showResolved,
                onChanged: (v) => setState(() => _showResolved = v),
              ),
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.search_off,
                  title: 'Nothing here',
                  message: 'Reports about lost and found items show up here.',
                  compact: true,
                )
              else
                for (final item in items)
                  _ItemCard(
                    item: item,
                    now: widget.clock?.call(),
                    onTap: () => _openDetail(item),
                  ),
            ],
          );
        },
      ),
    );
  }

  void _openDetail(LostFoundItem item) {
    final uid = StudentProfileScope.of(context)?.uid;
    final isAdmin = StudentProfileScope.of(context)?.role == 'admin';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _DetailSheet(
        item: item,
        canManage: item.ownerUid == uid,
        canDelete: item.ownerUid == uid || isAdmin,
        service: _service,
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap, this.now});

  final LostFoundItem item;
  final VoidCallback onTap;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final lost = item.kind == LostFoundKind.lost;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.gutterSm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Same square for every card: the photo, or a placeholder,
              // so cards with and without pictures line up.
              LostFoundPhoto.thumbnail(item: item),
              const SizedBox(width: AppSpacing.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 4,
                      children: [
                        StatusBadge(
                          label: item.kind.label,
                          tone: lost ? StatusTone.danger : StatusTone.success,
                          icon: lost
                              ? Icons.search
                              : Icons.inventory_2_outlined,
                          dense: true,
                        ),
                        if (item.resolved)
                          const StatusBadge(
                            label: 'Resolved',
                            tone: StatusTone.neutral,
                            icon: Icons.check,
                            dense: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleMedium,
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (item.location.isNotEmpty) item.location,
                        timeAgo(item.createdAt, now: now),
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSheet extends StatelessWidget {
  const _DetailSheet({
    required this.item,
    required this.canManage,
    required this.canDelete,
    required this.service,
  });

  final LostFoundItem item;
  final bool canManage;
  final bool canDelete;
  final LostFoundService service;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String done,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            LostFoundPhoto.banner(item: item),
            const SizedBox(height: AppSpacing.md),
            StatusBadge(
              label: item.kind.label,
              tone: item.kind == LostFoundKind.lost
                  ? StatusTone.danger
                  : StatusTone.success,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(item.title, style: context.textStyles.titleLarge),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(item.description, style: context.textStyles.bodyLarge),
            ],
            const SizedBox(height: AppSpacing.md),
            if (item.location.isNotEmpty)
              _line(context, Icons.place_outlined, item.location),
            _line(
              context,
              Icons.person_outline,
              'Posted by ${item.ownerName.isEmpty ? 'a student' : item.ownerName}',
            ),
            if (item.contact != null)
              _line(context, Icons.phone_outlined, 'Contact: ${item.contact}'),
            const SizedBox(height: AppSpacing.md),
            if (item.venueId != null)
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context)
                      .pushNamed(AppRoutes.map, arguments: item.venueId);
                },
                icon: const Icon(Icons.map_outlined),
                label: const Text('Show on map'),
              ),
            if (canManage)
              FilledButton.icon(
                onPressed: () => _run(
                  context,
                  () => service.setResolved(item.id, !item.resolved),
                  item.resolved ? 'Report reopened.' : 'Marked as resolved.',
                ),
                icon: Icon(item.resolved ? Icons.undo : Icons.check),
                label: Text(item.resolved ? 'Reopen' : 'Mark as resolved'),
              ),
            if (canDelete)
              TextButton.icon(
                onPressed: () => _run(
                  context,
                  () => service.delete(item.id),
                  'Report deleted.',
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete report'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _line(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: context.textStyles.bodyMedium)),
      ],
    ),
  );
}
