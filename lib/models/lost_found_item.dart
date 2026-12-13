import 'package:cloud_firestore/cloud_firestore.dart';

enum LostFoundKind {
  lost('Lost'),
  found('Found');

  const LostFoundKind(this.label);

  final String label;

  static LostFoundKind? fromName(Object? name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}

/// A lost or found item report.
class LostFoundItem {
  const LostFoundItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.location,
    required this.ownerUid,
    required this.ownerName,
    required this.createdAt,
    this.venueId,
    this.contact,
    this.imageBase64,
    this.resolved = false,
  });

  static const maxTitle = 80;
  static const maxDescription = 500;
  static const maxLocation = 80;
  static const maxContact = 60;

  final String id;
  final LostFoundKind kind;
  final String title;
  final String description;

  /// Where it was lost or found, in words.
  final String location;

  /// Building id on the campus map, if the poster picked one.
  final String? venueId;

  /// How to reach the poster (phone or hall), if they chose to share it.
  final String? contact;
  final String ownerUid;
  final String ownerName;
  final DateTime createdAt;
  final bool resolved;

  /// Optional photo: a small JPEG stored as base64 text in the document
  /// itself (see ImageCompressor). Null when the poster added no picture.
  final String? imageBase64;

  bool get hasImage => imageBase64 != null;

  /// Reports with missing or invalid fields throw [FormatException] so the
  /// service can skip them instead of crashing the list.
  factory LostFoundItem.fromMap(String id, Map<String, dynamic> d) {
    final kind = LostFoundKind.fromName(d['kind']);
    final created = d['createdAt'];
    if (kind == null ||
        d['title'] is! String ||
        d['ownerUid'] is! String ||
        created is! Timestamp) {
      throw FormatException('Lost & found report $id has invalid fields.');
    }
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return LostFoundItem(
      id: id,
      kind: kind,
      title: d['title'] as String,
      description: d['description'] is String ? d['description'] as String : '',
      location: d['location'] is String ? d['location'] as String : '',
      venueId: text(d['venueId']),
      contact: text(d['contact']),
      imageBase64: text(d['imageBase64']),
      ownerUid: d['ownerUid'] as String,
      ownerName: d['ownerName'] is String ? d['ownerName'] as String : '',
      createdAt: created.toDate(),
      resolved: d['status'] == 'resolved',
    );
  }
}

/// Open reports first, newest first; optionally one kind and a search.
List<LostFoundItem> visibleLostFound(
  List<LostFoundItem> all, {
  LostFoundKind? kind,
  String query = '',
  bool includeResolved = false,
}) {
  final q = query.trim().toLowerCase();
  final list = all.where((i) {
    if (!includeResolved && i.resolved) return false;
    if (kind != null && i.kind != kind) return false;
    if (q.isEmpty) return true;
    return i.title.toLowerCase().contains(q) ||
        i.description.toLowerCase().contains(q) ||
        i.location.toLowerCase().contains(q);
  }).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
}
