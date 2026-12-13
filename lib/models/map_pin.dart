import 'package:cloud_firestore/cloud_firestore.dart';

/// What a pin is for. Event and lost-item pins expire so the map stays tidy.
enum PinCategory {
  meeting('Meeting point', Duration.zero),
  study('Study spot', Duration.zero),
  lost('Lost item', Duration(days: 7)),
  event('Event', Duration(hours: 24)),
  other('Other', Duration.zero);

  const PinCategory(this.label, this.lifetime);

  final String label;

  /// How long the pin stays on the map. Zero means it never expires.
  final Duration lifetime;

  static PinCategory? byName(Object? name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    return null;
  }
}

/// A marker a student dropped on the campus map. Private pins are only
/// visible to their owner; public pins are visible to everyone.
class MapPin {
  const MapPin({
    required this.id,
    required this.ownerUid,
    required this.ownerName,
    required this.title,
    required this.category,
    required this.x,
    required this.y,
    required this.isPublic,
    required this.createdAt,
    this.note = '',
    this.expiresAt,
  });

  static const maxTitleLength = 60;
  static const maxNoteLength = 300;

  factory MapPin.fromMap(String id, Map<String, dynamic> data) {
    final category = PinCategory.byName(data['category']);
    final created = data['createdAt'];
    final expires = data['expiresAt'];
    final x = data['x'];
    final y = data['y'];
    if (data['ownerUid'] is! String ||
        data['title'] is! String ||
        category == null ||
        x is! num ||
        y is! num ||
        data['isPublic'] is! bool ||
        created is! Timestamp) {
      throw FormatException('Pin $id has invalid fields.');
    }
    return MapPin(
      id: id,
      ownerUid: data['ownerUid'] as String,
      ownerName: data['ownerName'] is String
          ? data['ownerName'] as String
          : 'Student',
      title: data['title'] as String,
      note: data['note'] is String ? data['note'] as String : '',
      category: category,
      x: x.toDouble(),
      y: y.toDouble(),
      isPublic: data['isPublic'] as bool,
      createdAt: created.toDate(),
      expiresAt: expires is Timestamp ? expires.toDate() : null,
    );
  }

  /// The document written to Firestore for a new pin.
  Map<String, dynamic> toNewDocument() => {
    'ownerUid': ownerUid,
    'ownerName': ownerName,
    'title': title,
    'note': note,
    'category': category.name,
    'x': x,
    'y': y,
    'isPublic': isPublic,
    'createdAt': FieldValue.serverTimestamp(),
    'expiresAt': expiresAt == null ? null : Timestamp.fromDate(expiresAt!),
  };

  final String id;
  final String ownerUid;
  final String ownerName;
  final String title;
  final String note;
  final PinCategory category;

  /// Position in map units (the SVG viewBox, 1460 x 2792).
  final double x;
  final double y;
  final bool isPublic;
  final DateTime createdAt;
  final DateTime? expiresAt;

  bool isExpired(DateTime now) =>
      expiresAt != null && !now.isBefore(expiresAt!);

  /// Public pins are visible to everyone, private pins only to their owner.
  bool isVisibleTo(String? uid) => isPublic || (uid != null && ownerUid == uid);

  /// When a new pin of [category] created at [now] should expire.
  static DateTime? expiryFor(PinCategory category, DateTime now) =>
      category.lifetime == Duration.zero ? null : now.add(category.lifetime);
}
