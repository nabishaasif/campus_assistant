import 'package:flutter/material.dart';

import '../navigation/app_navigation.dart';
import '../widgets/profile_avatar.dart';
import 'student_profile_scope.dart';
import '../theme/app_theme.dart';

// -----------------------------------------------------------------------------
// DRAWER
// Secondary navigation only. Home, Map, Canteen, Notices and Profile live in
// the bottom bar; the drawer keeps cafe shortcuts, courses and settings.
// Stateful because it stores WHICH item is open. Only one index can be stored,
// so only one item can be open at a time. The drawer is removed from the widget
// tree when it closes, so the state resets and every item starts closed.
// -----------------------------------------------------------------------------
class AppDrawer extends StatefulWidget {
  const AppDrawer({
    super.key,
    required this.selectedSection,
    required this.onOpenCanteen,
    required this.onSignOut,
  });

  final int selectedSection;
  final VoidCallback onOpenCanteen;
  final VoidCallback onSignOut;

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  bool _coursesExpanded = false;
  bool _canteenExpanded = false;

  void _toggleCourses() {
    setState(() {
      _coursesExpanded = !_coursesExpanded;
      if (_coursesExpanded) _canteenExpanded = false;
    });
  }

  void _toggleCanteen() {
    setState(() {
      _canteenExpanded = !_canteenExpanded;
      if (_canteenExpanded) _coursesExpanded = false;
    });
  }

  void _openCafe(BuildContext context, String route) {
    Navigator.pop(context);
    AppNavigation.goTo(context, AppRoutes.canteen);
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // Rounded right-hand corners like the design
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 40, // negative = pushes the image off the left edge
            width: 240, // fixed size; smaller number = smaller image
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.08,
                child: Image.asset(
                  'assets/comsats_logo_nobg.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // ---- Header: logo, title, close button, profile ----
                _drawerHeader(context),

                // ---- Scrollable menu items ----
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        _DrawerExpandable(
                          icon: Icons.restaurant,
                          label: 'Canteen',
                          selected: widget.selectedSection == 2,
                          expanded: _canteenExpanded,
                          onToggle: _toggleCanteen,
                          onHeaderTap: () {
                            Navigator.pop(context);
                            widget.onOpenCanteen();
                          },
                          children: [
                            _subItem(
                              context,
                              'New Cafe',
                              onTap: () =>
                                  _openCafe(context, AppRoutes.newCafe),
                            ),
                            _subItem(
                              context,
                              'Old Cafe',
                              onTap: () =>
                                  _openCafe(context, AppRoutes.oldCafe),
                            ),
                            _subItem(
                              context,
                              'Desi Cafe',
                              onTap: () =>
                                  _openCafe(context, AppRoutes.desiCafe),
                            ),
                          ],
                        ),
                        _DrawerExpandable(
                          icon: Icons.calendar_month_outlined,
                          label: 'Courses & Timetable',
                          selected: widget.selectedSection == 4,
                          expanded: _coursesExpanded,
                          onToggle: _toggleCourses,
                          children: [
                            _subItem(
                              context,
                              'Edit Courses',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.editCourses);
                              },
                            ),
                            _subItem(
                              context,
                              'Edit Timetable',
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.editTimetable);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // ---- Bottom actions ----
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Column(
                    children: [
                      _bottomItem(
                        icon: Icons.settings_outlined,
                        label: 'Settings & Preferences',
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white
                            : Colors.black87,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.of(context).pushNamed(AppRoutes.settings);
                        },
                      ),
                      _bottomItem(
                        icon: Icons.logout,
                        label: 'Sign Out',
                        color: const Color(0xFFC62828),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onSignOut();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profile = StudentProfileScope.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        // Soft blue fading into white, as in the design
        color: isDark ? Theme.of(context).scaffoldBackgroundColor : null,
        gradient: isDark
            ? null
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xE6E3EAFF), Color(0xE6FFFFFF)],
              ),
        borderRadius: const BorderRadius.only(topRight: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: logo + app name + close button
          Row(
            children: [
              // The university logo lives here
              Image.asset('assets/comsats_logo_nobg.png', height: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Campus Assistant',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: isDark ? Colors.white : AppTheme.primary,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: isDark ? Colors.white : null),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Row 2: avatar + user details
          Row(
            children: [
              ProfileAvatar(profile: profile, radius: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?.name ?? 'Account',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile?.email ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white : Colors.black54,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profile?.studentId != null ||
                        profile?.semester != null) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (profile?.studentId != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                profile!.studentId!,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (profile?.semester != null)
                            Text(
                              '${profile!.semester}${_ordinalSuffix(profile.semester!)} Semester',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white : Colors.black45,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _ordinalSuffix(int value) {
    if (value % 100 >= 11 && value % 100 <= 13) return 'th';
    return switch (value % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    };
  }

  // One sub-item row shown inside an expanded drawer tile
  Widget _subItem(
    BuildContext context,
    String label, {
    required VoidCallback onTap,
    bool selected = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? Colors.white
                    : selected
                    ? AppTheme.primary
                    : Colors.black26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: isDark
                      ? Colors.white
                      : selected
                      ? AppTheme.primary
                      : Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Row used in the bottom section (Settings / Help / Sign Out)
  Widget _bottomItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = Colors.black87,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.chevron_right,
              size: 20,
              color: color.withValues(alpha: 0.6),
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerExpandable extends StatelessWidget {
  const _DrawerExpandable({
    required this.icon,
    required this.label,
    required this.children,
    required this.expanded,
    required this.onToggle,
    this.onHeaderTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final List<Widget> children;
  final bool expanded; // controlled by the parent
  final VoidCallback onToggle;
  final VoidCallback? onHeaderTap;
  final bool selected; // blue highlight while collapsed (used by Home)

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          // Expanded -> light card, selected -> blue highlight, else none
          color: expanded
              ? isDark
                    ? AppTheme.darkCardBackground
                    : const Color(0xFFF4F6FD)
              : selected
              ? isDark
                    ? AppTheme.darkCardBackground
                    : const Color(0xFFF8EDFF)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: expanded
                ? isDark
                      ? Colors.white24
                      : const Color(0xFFDDE3FA)
                : Colors.transparent,
          ),
        ),
        child: Column(
          children: [
            // ---- Header row: arrow, icon, label ----
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onHeaderTap ?? onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                      onPressed: onToggle,
                      icon: AnimatedRotation(
                        turns: expanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: isDark ? Colors.white : Colors.black45,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      icon,
                      size: 22,
                      color: isDark ? Colors.white : AppTheme.primary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isDark ? Colors.white : AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---- Sub-items: animate open/closed ----
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.only(left: 20, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    )
                  // Zero-height placeholder, full width so the size animates cleanly
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
