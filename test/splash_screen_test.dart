import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_assistant/screens/splash_screen.dart';

void main() {
  testWidgets('splash screen completes after displaying its animation', (
    WidgetTester tester,
  ) async {
    var splashCompleted = false;

    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onComplete: () => splashCompleted = true)),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(splashCompleted, isFalse);

    await tester.pump(const Duration(seconds: 5));

    expect(splashCompleted, isTrue);

    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
  });
}
