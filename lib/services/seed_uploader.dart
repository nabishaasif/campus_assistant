import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/sample_schedule.dart';
import '../data/seed_data.dart';
import '../widgets/canteen/food_art.dart';
import '../models/cafe_location.dart';

/// What a sample data upload did, for showing to the admin.
class SeedResult {
  const SeedResult({
    required this.menuItems,
    required this.notices,
    this.rooms = 0,
    this.sessions = 0,
  });

  final int menuItems;
  final int notices;
  final int rooms;
  final int sessions;

  String get summary =>
      'Loaded $menuItems menu items, $notices notices, $rooms rooms and '
      '$sessions classes.';
}

/// Writes the sample data from data/seed_data.dart to Firestore.
///
/// Safe to run more than once: documents have fixed ids, menu items are
/// overwritten with the same values, and notices that already exist are
/// skipped (the security rules allow creating notices but not editing them).
/// Only an admin account passes the security rules.
class SeedUploader {
  SeedUploader({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static String menuCollection(CafeLocation cafe) => switch (cafe) {
    CafeLocation.newCafe => 'menu_items',
    CafeLocation.oldCafe => 'old_cafe_menu_items',
    CafeLocation.desiCafe => 'desi_cafe_menu_items',
  };

  Future<SeedResult> upload() async {
    var menuCount = 0;
    final batch = _firestore.batch();
    for (final entry in kSeedMenus.entries) {
      final collection = _firestore.collection(menuCollection(entry.key));
      for (final item in entry.value) {
        batch.set(collection.doc(item.id), {
          'name': item.name,
          'price': item.price,
          'preparationMinutes': item.minutes,
          'type': item.type,
          // Every sample item gets a built-in picture.
          'imageKey':
              item.imageKey ??
              FoodArt.resolve(name: item.name, type: item.type).key,
        });
        menuCount++;
      }
    }
    await batch.commit();

    var noticeCount = 0;
    final notices = _firestore.collection('notices');
    for (final notice in kSeedNotices) {
      final ref = notices.doc(notice.id);
      if ((await ref.get()).exists) continue;
      await ref.set({
        'title': notice.title,
        'body': notice.body,
        'category': notice.category,
        'type': 'official',
        'author': 'admin',
        if (notice.pinned) 'pinned': true,
        if (notice.venue != null) 'venue': notice.venue,
        if (notice.venueId != null) 'venueId': notice.venueId,
        if (notice.eventInDays != null)
          'eventDate': Timestamp.fromDate(
            DateTime(
              DateTime.now().year,
              DateTime.now().month,
              DateTime.now().day + notice.eventInDays!,
              15,
            ),
          ),
        'createdAt': FieldValue.serverTimestamp(),
      });
      noticeCount++;
    }

    // Rooms and weekly classes, written in batches (Firestore allows 500
    // writes per batch).
    final schedule = sampleSchedule;
    final writes =
        <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>[
          for (final r in schedule.rooms)
            (_firestore.collection('rooms').doc(r.id), r.toMap()),
          for (final c in schedule.sessions)
            (_firestore.collection('class_sessions').doc(c.id), c.toMap()),
        ];
    for (var i = 0; i < writes.length; i += 400) {
      final chunk = _firestore.batch();
      for (final (ref, data) in writes.skip(i).take(400)) {
        chunk.set(ref, data);
      }
      await chunk.commit();
    }

    return SeedResult(
      menuItems: menuCount,
      notices: noticeCount,
      rooms: schedule.rooms.length,
      sessions: schedule.sessions.length,
    );
  }
}
