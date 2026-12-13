import 'package:flutter/material.dart';

import '../navigation/app_navigation.dart';
import '../services/auth_service.dart';
import 'app_drawer.dart';
import 'profile_avatar.dart';
import 'student_profile_scope.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.selectedTab,
    required this.selectedDrawerSection,
    required this.child,
    this.backgroundColor,
    this.showBackButton = false,
    this.floatingActionButton,
  });

  /// Index into [AppNavigation.tabRoutes]: 0 Home, 1 Map, 2 Canteen,
  /// 3 Notices, 4 Profile. Screens opened from Home (courses, timetable)
  /// keep Home selected.
  final int selectedTab;
  final int selectedDrawerSection;
  final Widget child;
  final Color? backgroundColor;
  final bool showBackButton;

  /// Optional floating button, for example "Add pin" on the map.
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      drawer: AppDrawer(
        selectedSection: selectedDrawerSection,
        onOpenCanteen: () => AppNavigation.goTo(context, AppRoutes.canteen),
        onSignOut: () async {
          try {
            await AuthService().logout();
            if (!context.mounted) return;
            Navigator.of(context)
                .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
          } catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Sign out failed: $error')));
          }
        },
      ),
      appBar: AppBar(
        toolbarHeight: 64,
        iconTheme: const IconThemeData(size: 28, color: Colors.white),
        leading: showBackButton ? const BackButton() : null,
        title: Row(
          children: [
            Image.asset('assets/comsats_logo_nobg.png', height: 36),
            const SizedBox(width: 10),
            const Flexible(
              child: Text('Campus Assistant', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Semantics(
            button: true,
            label: 'Open profile',
            child: GestureDetector(
              onTap: () => AppNavigation.goTo(context, AppRoutes.profile),
              child: ProfileAvatar(
                profile: StudentProfileScope.of(context),
                radius: 18,
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: floatingActionButton,
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          if (index != selectedTab) {
            AppNavigation.goTo(context, AppNavigation.tabRoutes[index]);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: 'Canteen',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Notices',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
