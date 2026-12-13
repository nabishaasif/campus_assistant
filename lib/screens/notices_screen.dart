import 'package:flutter/material.dart';

import '../models/notice.dart';
import '../models/notice_category.dart';
import '../navigation/app_navigation.dart';
import '../services/notice_service.dart';
import '../theme/app_theme.dart';
import '../utils/notice_filters.dart';
import '../widgets/app_shell.dart';
import '../widgets/common/common.dart';
import '../widgets/notices/notice_card.dart';
import '../widgets/student_profile_scope.dart';

/// Campus notices: search, filter by category, pinned notices first.
class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key, this.service});

  /// Replaced by tests.
  final NoticeService? service;

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late final Stream<List<Notice>> _stream = (widget.service ?? NoticeService())
      .watch();

  NoticeSource _source = NoticeSource.all;
  NoticeCategory? _category;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final canPublish = StudentProfileScope.of(context)?.role == 'student';
    return AppShell(
      selectedTab: 3,
      selectedDrawerSection: 3,
      floatingActionButton: canPublish
          ? FloatingActionButton.extended(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.createNotice),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Post'),
            )
          : null,
      child: StreamBuilder<List<Notice>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorState(
              title: 'Could not load notices',
              error: snapshot.error,
            );
          }
          if (!snapshot.hasData) {
            return const LoadingSkeleton(itemCount: 5, itemHeight: 110);
          }
          return _page(snapshot.data!);
        },
      ),
    );
  }

  Widget _page(List<Notice> all) {
    final shown = visibleNotices(
      all,
      source: _source,
      category: _category,
      query: _query,
    );
    final filtering =
        _query.isNotEmpty || _category != null || _source != NoticeSource.all;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        96,
      ),
      children: [
        const PageHeader(
          title: 'Notices',
          subtitle: 'Official bulletins, events and student posts',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSearchField(
          hintText: 'Search notices',
          onChanged: (text) => setState(() => _query = text),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilterChipBar<NoticeSource>(
          padding: EdgeInsets.zero,
          options: const [
            FilterOption(value: NoticeSource.all, label: 'All'),
            FilterOption(value: NoticeSource.official, label: 'Official'),
            FilterOption(value: NoticeSource.student, label: 'Student'),
          ],
          selected: _source,
          onSelected: (v) => setState(() => _source = v),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilterChipBar<NoticeCategory?>(
          padding: EdgeInsets.zero,
          options: [
            const FilterOption(value: null, label: 'Any category'),
            for (final c in NoticeCategory.values)
              FilterOption(value: c, label: c.label),
          ],
          selected: _category,
          onSelected: (v) => setState(() => _category = v),
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          EmptyState(
            icon: filtering ? Icons.search_off : Icons.campaign_outlined,
            title: filtering ? 'No matching notices' : 'No notices yet',
            message: filtering
                ? 'Try a different search or filter.'
                : 'Notices from the university and your classmates will '
                      'show up here.',
            compact: true,
          )
        else
          for (final n in shown)
            NoticeCard(
              notice: n,
              onTap: () =>
                  Navigator.of(context)
                      .pushNamed(AppRoutes.noticeDetail, arguments: n),
            ),
      ],
    );
  }
}
