import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../admin_screens/admin_home.dart';
import '../cafe_managers_screens/cafe_manager_home.dart';
import '../services/canteen_service.dart';
import '../widgets/student_profile_scope.dart';
import 'signin_screen.dart';
import 'home_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final profileScope = context
        .dependOnInheritedWidgetOfExactType<StudentProfileScope>();
    if (profileScope == null || profileScope.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (profileScope.error != null) {
      return _authError(
        'Could not load your account profile: ${profileScope.error}',
      );
    }

    final profile = profileScope.profile;
    if (profile == null) {
      if (FirebaseAuth.instance.currentUser != null) {
        return _authError('Your account profile is missing from Firestore.');
      }
      return const SigninScreen();
    }

    switch (profile.role) {
      case 'admin':
        return const AdminDashboardScreen();
      case 'student':
        return const HomeScreen();
      case 'newcafemanager':
        return const CafeManagerDashboardScreen(
          cafe: CafeLocation.newCafe,
          cafeName: 'New Cafe',
        );
      case 'oldcafemanager':
        return const CafeManagerDashboardScreen(
          cafe: CafeLocation.oldCafe,
          cafeName: 'Old Cafe',
        );
      case 'desicafemanager':
        return const CafeManagerDashboardScreen(
          cafe: CafeLocation.desiCafe,
          cafeName: 'Desi Cafe',
        );
      default:
        return _authError(
          'Your account has no valid role. Contact an administrator.',
        );
    }
  }

  static Widget _authError(String message) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
