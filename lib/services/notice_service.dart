import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/notice.dart';
import '../models/notice_category.dart';

/// What a person fills in when writing a notice.
class NoticeDraft {
  const NoticeDraft({
    required this.title,
    required this.body,
    required this.category,
    this.pinned = false,
    this.eventDate,
    this.venue,
    this.venueId,
  });

  final String title;
  final String body;
  final NoticeCategory category;
  final bool pinned;
  final DateTime? eventDate;
  final String? venue;
  final String? venueId;
}

/// Reads and writes the `notices` collection.
class NoticeService {
  /// [source] replaces the live data; used by tests.
  NoticeService({Stream<List<Notice>>? source}) : _source = source;

  final Stream<List<Notice>>? _source;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Stream<List<Notice>> watch() {
    if (_source != null) return _source;
    try {
      return _db
          .collection('notices')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs.map(Notice.fromDoc).toList());
    } catch (error) {
      debugPrint('NoticeService: Firebase unavailable ($error)');
      return Stream.value(const []);
    }
  }

  /// Publishes a notice. Admins publish official notices, students publish
  /// student ones (the security rules enforce this).
  Future<void> publish(
    NoticeDraft draft, {
    required bool official,
    required String authorName,
    String? authorUid,
  }) {
    return _db.collection('notices').add({
      'title': draft.title.trim(),
      'body': draft.body.trim(),
      'category': draft.category.label,
      'type': official ? 'official' : 'student',
      'author': official ? 'admin' : authorName,
      if (!official && authorUid != null) 'authorUid': authorUid,
      if (official && draft.pinned) 'pinned': true,
      if (draft.category == NoticeCategory.event && draft.eventDate != null)
        'eventDate': Timestamp.fromDate(draft.eventDate!),
      if (draft.venue != null && draft.venue!.trim().isNotEmpty)
        'venue': draft.venue!.trim(),
      if (draft.venueId != null) 'venueId': draft.venueId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setPinned(String id, bool pinned) =>
      _db.collection('notices').doc(id).update({'pinned': pinned});

  Future<void> delete(String id) => _db.collection('notices').doc(id).delete();
}
