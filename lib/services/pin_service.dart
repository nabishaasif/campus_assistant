import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/map_pin.dart';

/// Reads and writes map pins in the `pins` collection.
///
/// Security rules only allow reading public pins and your own pins, so the
/// service runs two queries (public, and owned by you) and merges them.
class PinService {
  /// [source] replaces the live data; used by tests.
  PinService({Stream<List<MapPin>>? source}) : _source = source;

  final Stream<List<MapPin>>? _source;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Pins the student may see: all public pins plus their own private ones.
  /// Emits an empty list when signed out or when Firebase is unavailable.
  Stream<List<MapPin>> watchVisible(String? uid) {
    if (_source != null) return _source;
    if (uid == null) return Stream.value(const []);

    late final StreamController<List<MapPin>> controller;
    final subscriptions = <StreamSubscription<dynamic>>[];
    controller = StreamController<List<MapPin>>(
      onListen: () {
        FirebaseFirestore db;
        try {
          db = _db;
        } catch (error) {
          debugPrint('PinService: Firebase unavailable ($error)');
          controller.add(const []);
          return;
        }
        var publicPins = <MapPin>[];
        var ownPins = <MapPin>[];
        void emit() {
          final byId = {
            for (final p in [...publicPins, ...ownPins]) p.id: p,
          };
          controller.add(byId.values.toList());
        }

        void listen(Query<Map<String, dynamic>> query, bool isPublicQuery) {
          subscriptions.add(
            query.snapshots().listen((snapshot) {
              final pins = <MapPin>[];
              for (final doc in snapshot.docs) {
                try {
                  pins.add(MapPin.fromMap(doc.id, doc.data()));
                } on FormatException catch (e) {
                  debugPrint('PinService: skipped ${doc.id}: ${e.message}');
                }
              }
              if (isPublicQuery) {
                publicPins = pins;
              } else {
                ownPins = pins;
              }
              emit();
            }, onError: controller.addError),
          );
        }

        listen(db.collection('pins').where('isPublic', isEqualTo: true), true);
        listen(db.collection('pins').where('ownerUid', isEqualTo: uid), false);
      },
      onCancel: () async {
        for (final s in subscriptions) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }

  Future<void> add(MapPin pin) =>
      _db.collection('pins').add(pin.toNewDocument());

  Future<void> update(
    String id, {
    required String title,
    required String note,
    required PinCategory category,
    required bool isPublic,
  }) => _db.collection('pins').doc(id).update({
    'title': title,
    'note': note,
    'category': category.name,
    'isPublic': isPublic,
  });

  Future<void> delete(String id) => _db.collection('pins').doc(id).delete();

  /// One report per student per pin (the document id enforces that).
  Future<void> report({
    required String pinId,
    required String pinTitle,
    required String reporterUid,
  }) => _db.collection('pin_reports').doc('${pinId}_$reporterUid').set({
    'pinId': pinId,
    'pinTitle': pinTitle,
    'reporterUid': reporterUid,
    'createdAt': FieldValue.serverTimestamp(),
  });

  Stream<List<PinReport>> watchReports() => _db
      .collection('pin_reports')
      .snapshots()
      .map(
        (s) => s.docs.map((d) => PinReport.fromMap(d.id, d.data())).toList(),
      );

  Future<void> dismissReports(String pinId) async {
    final reports = await _db
        .collection('pin_reports')
        .where('pinId', isEqualTo: pinId)
        .get();
    final batch = _db.batch();
    for (final doc in reports.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  /// Admin: removes the pin and all reports about it.
  Future<void> deleteReportedPin(String pinId) async {
    await delete(pinId);
    await dismissReports(pinId);
  }
}

/// A student's report about a pin, shown to admins.
class PinReport {
  const PinReport({
    required this.id,
    required this.pinId,
    required this.pinTitle,
  });

  factory PinReport.fromMap(String id, Map<String, dynamic> data) => PinReport(
    id: id,
    pinId: data['pinId'] is String ? data['pinId'] as String : '',
    pinTitle: data['pinTitle'] is String ? data['pinTitle'] as String : 'Pin',
  );

  final String id;
  final String pinId;
  final String pinTitle;
}
