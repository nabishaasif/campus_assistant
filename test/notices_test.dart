import 'package:campus_assistant/models/notice.dart';
import 'package:campus_assistant/models/notice_category.dart';
import 'package:campus_assistant/models/student_profile.dart';
import 'package:campus_assistant/navigation/app_navigation.dart';
import 'package:campus_assistant/screens/notices/create_notice_screen.dart';
import 'package:campus_assistant/screens/notices_screen.dart';
import 'package:campus_assistant/services/notice_service.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/utils/notice_filters.dart';
import 'package:campus_assistant/widgets/student_profile_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 14, 12);

Notice _n(
  String id,
  String title, {
  String category = 'General',
  bool official = true,
  bool pinned = false,
  int hoursAgo = 1,
  String body = 'Body text',
}) => Notice(
  id: id,
  title: title,
  body: body,
  category: category,
  isOfficial: official,
  author: official ? 'admin' : 'Sara',
  createdAt: _now.subtract(Duration(hours: hoursAgo)),
  pinned: pinned,
);

class _FakeService extends NoticeService {
  _FakeService(List<Notice> notices) : super(source: Stream.value(notices));

  NoticeDraft? published;
  bool? official;

  @override
  Future<void> publish(
    NoticeDraft draft, {
    required bool official,
    required String authorName,
    String? authorUid,
  }) async {
    published = draft;
    this.official = official;
  }
}

StudentProfile _profile(String role) =>
    StudentProfile(uid: 'u1', name: 'Sara', email: 's@x.com', role: role);

void main() {
  test('legacy labels map to the new categories', () {
    expect(
      NoticeCategory.fromLabel('Examination Dept'),
      NoticeCategory.academic,
    );
    expect(NoticeCategory.fromLabel('Library'), NoticeCategory.academic);
    expect(NoticeCategory.fromLabel('CS Society'), NoticeCategory.society);
    expect(NoticeCategory.fromLabel('Administration'), NoticeCategory.general);
    expect(NoticeCategory.fromLabel('lost & found'), NoticeCategory.lostFound);
    expect(NoticeCategory.fromLabel(null), NoticeCategory.general);
    expect(NoticeCategory.urgent.adminOnly, isTrue);
  });

  test('pinned first, then newest; filters and search apply', () {
    final all = [
      _n('a', 'Old news', hoursAgo: 30),
      _n('b', 'Fresh news', hoursAgo: 1),
      _n('c', 'Pinned rule', pinned: true, hoursAgo: 100),
      _n(
        'd',
        'Cricket trials',
        category: 'Sports',
        official: false,
        hoursAgo: 0,
      ),
    ];
    expect(visibleNotices(all).map((n) => n.id), ['c', 'd', 'b', 'a']);
    expect(visibleNotices(all, source: NoticeSource.student).map((n) => n.id), [
      'd',
    ]);
    expect(
      visibleNotices(all, category: NoticeCategory.sports).map((n) => n.id),
      ['d'],
    );
    expect(visibleNotices(all, query: 'RULE').map((n) => n.id), ['c']);
  });

  test('urgent banner picks the newest recent urgent notice', () {
    final all = [
      _n('a', 'Old urgent', category: 'Urgent', hoursAgo: 200),
      _n('b', 'Campus closed', category: 'Urgent', hoursAgo: 2),
      _n('c', 'Normal'),
    ];
    expect(urgentBanner(all, _now)?.id, 'b');
    expect(urgentBanner([all[0], all[2]], _now), isNull);
  });

  testWidgets('notices screen lists, searches and filters', (tester) async {
    final service = _FakeService([
      _n('a', 'Mid-term schedule', category: 'Academic'),
      _n('b', 'Bus change', category: 'General'),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: NoticesScreen(service: service),
      ),
    );
    await tester.pump();
    expect(find.text('Mid-term schedule'), findsOneWidget);
    expect(find.text('Bus change'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bus');
    await tester.pump();
    expect(find.text('Mid-term schedule'), findsNothing);
    expect(find.text('Bus change'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No matching notices'), findsOneWidget);
  });

  testWidgets('students see a Post button, admins do not', (tester) async {
    Future<void> pump(String role) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        StudentProfileScope(
          profile: _profile(role),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: NoticesScreen(service: _FakeService([_n('a', 'Hello')])),
          ),
        ),
      );
      await tester.pump();
    }

    await pump('student');
    expect(find.text('Post'), findsOneWidget);
    await pump('admin');
    expect(find.text('Post'), findsNothing);
  });

  testWidgets('create screen hides Urgent from students and publishes', (
    tester,
  ) async {
    final service = _FakeService(const []);
    await tester.pumpWidget(
      StudentProfileScope(
        profile: _profile('student'),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {AppRoutes.notices: (_) => const SizedBox()},
          home: CreateNoticeScreen(service: service, clock: () => _now),
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButtonFormField<NoticeCategory>));
    await tester.pumpAndSettle();
    expect(find.text('Urgent'), findsNothing);
    expect(find.text('Academic'), findsWidgets);
    await tester.tap(find.text('Academic').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Publish'));
    await tester.pump();
    expect(find.text('Required'), findsNWidgets(2));
    expect(service.published, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Study group');
    await tester.enterText(fields.at(1), 'Tonight in the library');
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();
    expect(service.published?.title, 'Study group');
    expect(service.published?.category, NoticeCategory.academic);
    expect(service.official, isFalse);
  });

  testWidgets('admin sees Urgent and the pin switch', (tester) async {
    await tester.pumpWidget(
      StudentProfileScope(
        profile: _profile('admin'),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: CreateNoticeScreen(service: _FakeService(const [])),
        ),
      ),
    );
    expect(find.text('Pin to the top'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<NoticeCategory>));
    await tester.pumpAndSettle();
    expect(find.text('Urgent'), findsWidgets);
  });
}
