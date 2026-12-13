import '../models/notice.dart';
import '../models/notice_category.dart';

enum NoticeSource { all, official, student }

/// Applies the notice screen's filters, search and ordering.
///
/// Pinned notices come first, then newest first.
List<Notice> visibleNotices(
  List<Notice> all, {
  NoticeSource source = NoticeSource.all,
  NoticeCategory? category,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  final result = all.where((n) {
    if (source == NoticeSource.official && !n.isOfficial) return false;
    if (source == NoticeSource.student && n.isOfficial) return false;
    if (category != null && n.categoryType != category) return false;
    if (q.isEmpty) return true;
    return n.title.toLowerCase().contains(q) ||
        n.body.toLowerCase().contains(q) ||
        (n.venue ?? '').toLowerCase().contains(q);
  }).toList();
  result.sort((a, b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    return b.createdAt.compareTo(a.createdAt);
  });
  return result;
}

/// The newest urgent notice from the last [within], if any.
Notice? urgentBanner(
  List<Notice> all,
  DateTime now, {
  Duration within = const Duration(days: 3),
}) {
  final urgent =
      all
          .where((n) => n.isUrgent && now.difference(n.createdAt) <= within)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return urgent.isEmpty ? null : urgent.first;
}
