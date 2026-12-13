import 'package:cloud_firestore/cloud_firestore.dart';

import 'notice_category.dart';

class Notice {
  final String id;
  final String title;
  final String body;

  /// The label as saved in Firestore. Use [categoryType] for logic.
  final String category;
  final bool isOfficial;
  final String author;
  final DateTime createdAt;

  /// Pinned notices stay at the top of the list (admins only).
  final bool pinned;

  /// For events: when it happens, and where.
  final DateTime? eventDate;
  final String? venue;

  /// Id of a building on the campus map, so the notice can show it.
  final String? venueId;

  /// Uid of the student who wrote it (null for official or older notices).
  final String? authorUid;

  const Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.isOfficial,
    required this.author,
    required this.createdAt,
    this.pinned = false,
    this.eventDate,
    this.venue,
    this.venueId,
    this.authorUid,
  });

  NoticeCategory get categoryType => NoticeCategory.fromLabel(category);
  bool get isUrgent => categoryType == NoticeCategory.urgent;
  bool get isEvent => categoryType == NoticeCategory.event;
  String get authorLabel => isOfficial
      ? 'Admin'
      : author.isEmpty
      ? 'Student'
      : author;

  factory Notice.fromMap(String id, Map<String, dynamic> d) {
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return Notice(
      id: id,
      title: d['title'] ?? '',
      body: d['body'] ?? '',
      category: d['category'] ?? 'General',
      isOfficial: d['type'] == 'official',
      author: d['author'] ?? '',
      createdAt: date(d['createdAt']) ?? DateTime.now(),
      pinned: d['pinned'] == true,
      eventDate: date(d['eventDate']),
      venue: text(d['venue']),
      venueId: text(d['venueId']),
      authorUid: text(d['authorUid']),
    );
  }

  factory Notice.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Notice.fromMap(doc.id, doc.data() ?? {});
}
