import 'package:campus_assistant/utils/auth_helpers.dart';
import 'package:campus_assistant/widgets/password_strength_meter.dart';
import 'package:campus_assistant/theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Firebase error codes become friendly sentences', () {
    String msg(String code, {bool up = false}) => friendlyAuthError(
      FirebaseException(plugin: 'firebase_auth', code: code),
      signingUp: up,
    );
    expect(msg('wrong-password'), 'Email or password is incorrect.');
    expect(msg('invalid-credential'), 'Email or password is incorrect.');
    expect(msg('network-request-failed'), contains('internet'));
    expect(msg('email-already-in-use'), contains('already exists'));
    expect(msg('something-new'), contains('Sign in failed'));
    expect(msg('something-new', up: true), contains('Account creation'));
    expect(friendlyAuthError(StateError('x')), contains('Sign in failed'));
  });

  test('email validation', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('sara@'), isNotNull);
    expect(validateEmail('sara@x'), isNotNull);
    expect(validateEmail(' sara@cuiwah.edu.pk '), isNull);
  });

  test('registration number validation and normalising', () {
    expect(validateStudentId('FA22-BCS-045'), isNull);
    expect(validateStudentId('fa22-bcs-045'), isNull);
    expect(validateStudentId('FA22BCS045'), isNotNull);
    expect(validateStudentId(''), isNotNull);
    expect(normalizeStudentId(' fa22-bcs-045 '), 'FA22-BCS-045');
  });

  test('password rules and strength', () {
    expect(validateNewPassword('short1'), isNotNull);
    expect(validateNewPassword('longpassword'), isNotNull); // no digit
    expect(validateNewPassword('longpass1'), isNull);
    expect(passwordStrength(''), PasswordStrength.empty);
    expect(passwordStrength('abc'), PasswordStrength.weak);
    expect(passwordStrength('abcdefgh1'), PasswordStrength.fair);
    expect(passwordStrength('Abcdefgh1'), PasswordStrength.good);
    expect(passwordStrength('Abcdefgh1!xyz'), PasswordStrength.strong);
  });

  testWidgets('strength meter shows the label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: PasswordStrengthMeter(password: 'Abcdefgh1!xyz'),
        ),
      ),
    );
    expect(find.text('Strong'), findsOneWidget);
  });
}
