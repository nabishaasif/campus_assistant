import 'package:firebase_core/firebase_core.dart';

/// Turns a Firebase sign-in or sign-up error into a sentence a student can
/// act on. Falls back to a generic message for unknown errors.
String friendlyAuthError(Object error, {bool signingUp = false}) {
  final code = error is FirebaseException ? error.code : '';
  switch (code) {
    case 'invalid-email':
      return 'That email address does not look right.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'invalid-login-credentials':
      return 'Email or password is incorrect.';
    case 'user-disabled':
      return 'This account has been disabled. Contact the administration.';
    case 'too-many-requests':
      return 'Too many attempts. Wait a few minutes and try again.';
    case 'network-request-failed':
      return 'No internet connection. Check your network and try again.';
    case 'email-already-in-use':
      return 'An account with this email already exists. Try signing in.';
    case 'weak-password':
      return 'Choose a stronger password (at least 8 characters).';
    case 'operation-not-allowed':
      return 'Email sign-in is turned off for this app.';
    case 'permission-denied':
      return 'You do not have permission to do that.';
  }
  return signingUp
      ? 'Account creation failed. Please try again.'
      : 'Sign in failed. Please check your details and try again.';
}

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(v))
    return 'Enter a valid email, like name@email.com';
  return null;
}

final _studentIdPattern = RegExp(r'^[A-Za-z]{2}\d{2}-[A-Za-z]{2,4}-\d{3}$');

/// Registration numbers look like `FA22-BCS-045`.
String? validateStudentId(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter your registration number';
  if (!_studentIdPattern.hasMatch(v)) {
    return 'Use the format FA22-BCS-045';
  }
  return null;
}

String normalizeStudentId(String value) => value.trim().toUpperCase();

/// How strong a password is, from 0 (empty) to 4 (strong).
enum PasswordStrength {
  empty('', 0),
  weak('Weak', 1),
  fair('Fair', 2),
  good('Good', 3),
  strong('Strong', 4);

  const PasswordStrength(this.label, this.score);

  final String label;
  final int score;
}

PasswordStrength passwordStrength(String password) {
  if (password.isEmpty) return PasswordStrength.empty;
  var points = 0;
  if (password.length >= 8) points++;
  if (password.length >= 12) points++;
  if (RegExp(r'[a-z]').hasMatch(password) &&
      RegExp(r'[A-Z]').hasMatch(password)) {
    points++;
  }
  if (RegExp(r'\d').hasMatch(password)) points++;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) points++;
  if (password.length < 6) return PasswordStrength.weak;
  if (points <= 1) return PasswordStrength.weak;
  if (points == 2) return PasswordStrength.fair;
  if (points == 3) return PasswordStrength.good;
  return PasswordStrength.strong;
}

/// Firebase needs at least 6 characters; we ask for 8 and a number.
String? validateNewPassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Create a password';
  if (v.length < 8) return 'Use at least 8 characters';
  if (!RegExp(r'\d').hasMatch(v)) return 'Add at least one number';
  return null;
}
