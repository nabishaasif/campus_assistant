import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'app_router.dart';
import 'firebase_options.dart';
import 'screens/auth_wrapper.dart';
import 'screens/splash_screen.dart';
import 'services/student_profile_service.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode_controller.dart';
import 'widgets/student_profile_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final themeController = ThemeModeController();
  await themeController.load();
  runApp(CampusAssistantApp(themeController: themeController));
}

class CampusAssistantApp extends StatefulWidget {
  const CampusAssistantApp({super.key, required this.themeController});

  final ThemeModeController themeController;

  @override
  State<CampusAssistantApp> createState() => _CampusAssistantAppState();
}

class _CampusAssistantAppState extends State<CampusAssistantApp> {
  @override
  void dispose() {
    widget.themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return _buildApp(profile: null, profileError: authSnapshot.error);
        }
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return _buildApp(profile: null, profileLoading: true);
        }

        final user = authSnapshot.data;
        if (user == null) return _buildApp(profile: null);

        return StreamBuilder<StudentProfile?>(
          stream: StudentProfileService().watchProfile(user.uid),
          builder: (context, profileSnapshot) {
            return _buildApp(
              profile: profileSnapshot.data,
              profileLoading:
                  profileSnapshot.connectionState == ConnectionState.waiting,
              profileError: profileSnapshot.error,
            );
          },
        );
      },
    );
  }

  Widget _buildApp({
    required StudentProfile? profile,
    bool profileLoading = false,
    Object? profileError,
  }) {
    return AnimatedBuilder(
      animation: widget.themeController,
      builder: (context, _) => StudentProfileScope(
        profile: profile,
        isLoading: profileLoading,
        error: profileError,
        child: ThemeModeScope(
          controller: widget.themeController,
          child: MaterialApp(
            // Browser tab title on web, and the app name in Android's
            // recent-apps screen.
            title: 'Campus Assistant',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: widget.themeController.themeMode,
            home: const _StartupGate(),
            onGenerateRoute: AppRouter.onGenerateRoute,
          ),
        ),
      ),
    );
  }
}

class _StartupGate extends StatefulWidget {
  const _StartupGate();

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (!_showSplash) return const AuthWrapper();

    return SplashScreen(
      onComplete: () {
        if (mounted) {
          setState(() => _showSplash = false);
        }
      },
    );
  }
}
