import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/lost_found_item.dart';

/// Reads and writes the `lost_found` collection.
class LostFoundService {
  /// [source] replaces the live data; used by tests.
  LostFoundService({Stream<List<LostFoundItem>>? source}) : _source = source;

  final Stream<List<LostFoundItem>>? _source;

  CollectionReference<Map<String, dynamic>>? get _items {
    try {
      return FirebaseFirestore.instance.collection('lost_found');
    } catch (error) {
      debugPrint('LostFoundService: Firebase unavailable ($error)');
      return null;
    }
  }

  Stream<List<LostFoundItem>> watch() {
    if (_source != null) return _source;
    final items = _items;
    if (items == null) return Stream.value(const []);
    return items.orderBy('createdAt', descending: true).snapshots().map((s) {
      final list = <LostFoundItem>[];
      for (final doc in s.docs) {
        try {
          list.add(LostFoundItem.fromMap(doc.id, doc.data()));
        } on FormatException catch (e) {
          debugPrint('LostFoundService: skipped ${doc.id}: ${e.message}');
        }
      }
      return list;
    });
  }

  Future<void> report({
    required LostFoundKind kind,
    required String title,
    required String description,
    required String location,
    required String ownerUid,
    required String ownerName,
    String? venueId,
    String? contact,
    String? imageBase64,
  }) {
    final items = _items;
    if (items == null) throw StateError('Firebase is not available.');
    return items.add({
      'kind': kind.name,
      'title': title.trim(),
      'description': description.trim(),
      'location': location.trim(),
      if (venueId != null) 'venueId': venueId,
      if (contact != null && contact.trim().isNotEmpty)
        'contact': contact.trim(),
      // Optional picture. Left out entirely when there is none.
      if (imageBase64 != null && imageBase64.isNotEmpty)
        'imageBase64': imageBase64,
      'ownerUid': ownerUid,
      'ownerName': ownerName,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setResolved(String id, bool resolved) =>
      _items!.doc(id).update({'status': resolved ? 'resolved' : 'open'});

  Future<void> delete(String id) => _items!.doc(id).delete();
}
