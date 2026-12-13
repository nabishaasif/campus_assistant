import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_assistant/screens/signin_screen.dart';
import 'package:campus_assistant/theme/app_theme.dart';

Widget _app(ThemeMode mode) => MaterialApp(
  theme: AppTheme.lightTheme,
  darkTheme: AppTheme.darkTheme,
  themeMode: mode,
  home: const SigninScreen(),
);

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Sign in screen shows the portal layout ($mode)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(mode));

      expect(find.text('Student Portal'), findsOneWidget);
      // The university logo replaces the old graduation-cap badge.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'assets/comsats_logo_round.png',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.school_outlined), findsNothing);
      expect(find.text('Campus Assistant'), findsOneWidget);
      expect(find.text('Student Sign In'), findsOneWidget);
      expect(find.text('Student email'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Free Rooms'), findsOneWidget);
      expect(find.text('Notices'), findsOneWidget);
      expect(find.text('Canteen Order'), findsOneWidget);
      // No campus selector and no third-party sign in.
      expect(find.text('Campus'), findsNothing);
      expect(find.textContaining('Microsoft'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Password show/hide toggles', (tester) async {
    await tester.pumpWidget(_app(ThemeMode.light));
    EditableText field() => tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('signin-password')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field().obscureText, isTrue);
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(field().obscureText, isFalse);
  });

  testWidgets('Empty form shows validation errors, not a sign in', (
    tester,
  ) async {
    await tester.pumpWidget(_app(ThemeMode.light));
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Enter your password'), findsWidgets);
  });

  testWidgets('Shortcut tile asks to sign in first', (tester) async {
    await tester.pumpWidget(_app(ThemeMode.light));
    await tester.ensureVisible(find.text('Notices'));
    await tester.tap(find.text('Notices'));
    await tester.pump();
    expect(find.text('Sign in to open Notices.'), findsOneWidget);
  });

  testWidgets('Sign Up link is still there and tappable', (tester) async {
    // The sign up screen itself needs Firebase, so only check the link here.
    await tester.pumpWidget(_app(ThemeMode.light));
    final link = find.widgetWithText(TextButton, 'Sign Up');
    expect(link, findsOneWidget);
    expect(tester.widget<TextButton>(link).onPressed, isNotNull);
  });
}
