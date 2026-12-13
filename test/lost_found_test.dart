import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_assistant/models/lost_found_item.dart';
import 'package:campus_assistant/models/student_profile.dart';
import 'package:campus_assistant/screens/lost_found/lost_found_screen.dart';
import 'package:campus_assistant/screens/lost_found/report_item_screen.dart';
import 'package:campus_assistant/services/lost_found_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/lost_found/lost_found_photo.dart';
import 'package:campus_assistant/widgets/student_profile_scope.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 14, 12);

/// A valid 1x1 PNG.
final _pngBytes = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  ),
);

LostFoundItem _item(
  String id,
  String title,
  LostFoundKind kind, {
  bool resolved = false,
  int hoursAgo = 1,
  String location = 'Library',
  String? imageBase64,
}) => LostFoundItem(
  id: id,
  kind: kind,
  title: title,
  description: '',
  location: location,
  ownerUid: 'u1',
  ownerName: 'Sara',
  createdAt: _now.subtract(Duration(hours: hoursAgo)),
  resolved: resolved,
  imageBase64: imageBase64,
);

class _Fake extends LostFoundService {
  _Fake(List<LostFoundItem> items) : super(source: Stream.value(items));

  Map<String, Object?>? reported;

  @override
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
  }) async {
    reported = {
      'kind': kind,
      'title': title,
      'owner': ownerUid,
      'image': imageBase64,
    };
  }
}

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _student = StudentProfile(
  uid: 'u1',
  name: 'Sara',
  email: 's@x.com',
  role: 'student',
);

void main() {
  test('fromMap parses a report and rejects broken ones', () {
    final item = LostFoundItem.fromMap('a', {
      'kind': 'found',
      'title': 'Keys',
      'ownerUid': 'u1',
      'status': 'resolved',
      'createdAt': Timestamp.fromDate(_now),
    });
    expect(item.kind, LostFoundKind.found);
    expect(item.resolved, isTrue);
    expect(
      () => LostFoundItem.fromMap('b', {'kind': 'nope'}),
      throwsFormatException,
    );
  });

  test('filtering hides resolved, applies kind, search and ordering', () {
    final all = [
      _item('a', 'Black wallet', LostFoundKind.lost, hoursAgo: 5),
      _item('b', 'Umbrella', LostFoundKind.found, hoursAgo: 1),
      _item('c', 'Old keys', LostFoundKind.lost, resolved: true),
    ];
    expect(visibleLostFound(all).map((i) => i.id), ['b', 'a']);
    expect(visibleLostFound(all, includeResolved: true).length, 3);
    expect(visibleLostFound(all, kind: LostFoundKind.lost).map((i) => i.id), [
      'a',
    ]);
    expect(visibleLostFound(all, query: 'UMB').map((i) => i.id), ['b']);
  });

  testWidgets('board lists reports and filters by kind', (tester) async {
    await tester.pumpWidget(
      StudentProfileScope(
        profile: _student,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: LostFoundScreen(
            service: _Fake([
              _item('a', 'Black wallet', LostFoundKind.lost),
              _item('b', 'Umbrella', LostFoundKind.found),
            ]),
            clock: () => _now,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Black wallet'), findsOneWidget);
    expect(find.text('Umbrella'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Found'));
    await tester.pump();
    expect(find.text('Black wallet'), findsNothing);
    expect(find.text('Umbrella'), findsOneWidget);
  });

  testWidgets('report form validates and posts', (tester) async {
    _tallScreen(tester);
    final service = _Fake(const []);
    await tester.pumpWidget(
      StudentProfileScope(
        profile: _student,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ReportItemScreen(service: service),
        ),
      ),
    );
    await tester.tap(find.text('Post report'));
    await tester.pump();
    expect(find.text('Required'), findsNWidgets(2));
    expect(service.reported, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Blue bottle');
    await tester.enterText(fields.at(2), 'Cafeteria');
    await tester.tap(find.text('Post report'));
    await tester.pumpAndSettle();
    expect(service.reported?['title'], 'Blue bottle');
    expect(service.reported?['owner'], 'u1');
    // No photo was added, and that is fine.
    expect(service.reported?['image'], isNull);
  });

  testWidgets('report form can attach and remove an optional photo', (
    tester,
  ) async {
    _tallScreen(tester);
    final service = _Fake(const []);
    await tester.pumpWidget(
      StudentProfileScope(
        profile: _student,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ReportItemScreen(
            service: service,
            photoSource: (_) async => _pngBytes,
            compressPhoto: (bytes) async => base64Encode(bytes),
          ),
        ),
      ),
    );
    expect(find.text('Add a photo (optional)'), findsOneWidget);

    await tester.ensureVisible(find.text('Gallery'));
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Remove photo'), findsOneWidget);
    expect(find.text('Add a photo (optional)'), findsNothing);

    // Remove it again: back to the empty box.
    await tester.ensureVisible(find.text('Remove photo'));
    await tester.tap(find.text('Remove photo'));
    await tester.pump();
    expect(find.text('Add a photo (optional)'), findsOneWidget);

    // Add it once more and post.
    await tester.ensureVisible(find.text('Gallery'));
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Blue bottle');
    await tester.enterText(fields.at(2), 'Cafeteria');
    await tester.ensureVisible(find.text('Post report'));
    await tester.tap(find.text('Post report'));
    await tester.pumpAndSettle();
    expect(service.reported?['image'], base64Encode(_pngBytes));
  });

  test('fromMap reads the optional photo', () {
    final base = {
      'kind': 'lost',
      'title': 'Keys',
      'ownerUid': 'u1',
      'createdAt': Timestamp.fromDate(_now),
    };
    expect(LostFoundItem.fromMap('a', base).hasImage, isFalse);
    final withPhoto = LostFoundItem.fromMap('b', {
      ...base,
      'imageBase64': 'abc',
    });
    expect(withPhoto.imageBase64, 'abc');
    expect(
      LostFoundItem.fromMap('c', {...base, 'imageBase64': ''}).hasImage,
      isFalse,
    );
  });

  for (final dark in [false, true]) {
    testWidgets(
      'cards show the photo or a placeholder (${dark ? 'dark' : 'light'})',
      (tester) async {
        _tallScreen(tester);
        await tester.pumpWidget(
          StudentProfileScope(
            profile: _student,
            child: MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              home: LostFoundScreen(
                service: _Fake([
                  _item('a', 'Black wallet', LostFoundKind.lost),
                  _item(
                    'b',
                    'Umbrella',
                    LostFoundKind.found,
                    imageBase64: base64Encode(_pngBytes),
                    hoursAgo: 2,
                  ),
                  _item(
                    'c',
                    'Broken photo',
                    LostFoundKind.found,
                    imageBase64: 'not base64!',
                    hoursAgo: 3,
                  ),
                ]),
                clock: () => _now,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(LostFoundPhoto), findsNWidgets(3));
        // Only the valid photo becomes an image; the others are placeholders.
        expect(
          find.descendant(
            of: find.byType(LostFoundPhoto),
            matching: find.byType(Image),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Detail sheet: a placeholder banner for an item without a photo.
        await tester.tap(find.text('Black wallet'));
        await tester.pumpAndSettle();
        expect(find.text('No photo added'), findsOneWidget);
      },
    );
  }
}
