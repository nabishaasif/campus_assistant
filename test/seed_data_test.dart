import 'package:campus_assistant/data/campus_map_data.dart';
import 'package:campus_assistant/data/seed_data.dart';
import 'package:campus_assistant/models/cafe_location.dart';
import 'package:campus_assistant/models/menu_item.dart';
import 'package:campus_assistant/models/notice_category.dart';
import 'package:campus_assistant/services/seed_uploader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every cafe has a seeded menu with valid items', () {
    for (final cafe in CafeLocation.values) {
      final items = kSeedMenus[cafe]!;
      expect(items.length, greaterThanOrEqualTo(10), reason: '$cafe');
      for (final item in items) {
        expect(item.name, isNotEmpty);
        expect(item.price, greaterThanOrEqualTo(0));
        expect(item.minutes, inInclusiveRange(1, 1440));
        expect(CanteenMenuItem.types, contains(item.type), reason: item.id);
      }
    }
  });

  test('seed ids are unique so reloading never duplicates', () {
    final menuIds = [
      for (final items in kSeedMenus.values) ...items.map((i) => i.id),
    ];
    expect(menuIds.toSet().length, menuIds.length);
    final noticeIds = kSeedNotices.map((n) => n.id).toList();
    expect(noticeIds.toSet().length, noticeIds.length);
  });

  test('seed notices fit the Firestore rules limits', () {
    for (final notice in kSeedNotices) {
      expect(notice.title.length, inInclusiveRange(1, 120));
      expect(notice.body.length, inInclusiveRange(1, 3000));
      expect(notice.category, isNotEmpty);
      // Every seed category must be one the app knows (no silent fallback).
      expect(
        NoticeCategory.values.map((c) => c.label),
        contains(notice.category),
      );
      if (notice.venueId != null) {
        expect(kShapes.map((s) => s.id), contains(notice.venueId));
      }
    }
  });

  test('each cafe maps to its own menu collection', () {
    expect(SeedUploader.menuCollection(CafeLocation.newCafe), 'menu_items');
    expect(
      SeedUploader.menuCollection(CafeLocation.oldCafe),
      'old_cafe_menu_items',
    );
    expect(
      SeedUploader.menuCollection(CafeLocation.desiCafe),
      'desi_cafe_menu_items',
    );
  });
}
