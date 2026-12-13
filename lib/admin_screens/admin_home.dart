import 'package:flutter/material.dart';

import '../navigation/app_navigation.dart';
import '../services/auth_service.dart';
import '../services/seed_uploader.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _loadSampleData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Load sample data?'),
        content: const Text(
          'Adds demo menu items to all three cafes, a few official notices, and the room and class schedule. '
          'Existing sample items are refreshed; nothing else is changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Load'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await SeedUploader().upload();
      messenger.showSnackBar(SnackBar(content: Text(result.summary)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not load sample data: $error')),
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await AuthService().logout();
      if (!context.mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Sign out failed: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              'Campus Assistant',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Admin',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Admin Dashboard',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text('Manage campus modules', style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          AdminCard(
            icon: Icons.menu_book,
            title: 'Edit Departments & Courses',
            subtitle: 'Manage departments, courses, and schedules',
            onTap: () =>
                Navigator.of(context)
                    .pushNamed(AppRoutes.adminDepartmentsCourses),
          ),
          AdminCard(
            icon: Icons.restaurant,
            title: 'Edit New Cafe Information',
            subtitle:
                'Manage New Cafe menu items, prices, and preparation times',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminNewCafe),
          ),
          AdminCard(
            icon: Icons.restaurant,
            title: 'Edit Old Cafe Information',
            subtitle:
                'Manage Old Cafe menu items, prices, and preparation times',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminOldCafe),
          ),
          AdminCard(
            icon: Icons.restaurant,
            title: 'Edit Desi Cafe Information',
            subtitle:
                'Manage Desi Cafe menu items, prices, and preparation times',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminDesiCafe),
          ),
          AdminCard(
            icon: Icons.campaign,
            title: 'Edit Notices Information',
            subtitle: 'Publish, edit, or remove campus notices',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminNotices),
          ),
          AdminCard(
            icon: Icons.event_available_outlined,
            title: 'Book a Room',
            subtitle: 'Reserve a room for a date and time range',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminBookRoom),
          ),
          AdminCard(
            icon: Icons.event_note_outlined,
            title: 'Manage Bookings',
            subtitle: 'See upcoming bookings and cancel them',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminBookings),
          ),
          AdminCard(
            icon: Icons.flag_outlined,
            title: 'Reported Map Pins',
            subtitle: 'Review pins students have reported',
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.adminReportedPins),
          ),
          AdminCard(
            icon: Icons.dataset_outlined,
            title: 'Load Sample Data',
            subtitle: 'Fill the cafes and notices with demo content',
            onTap: () => _loadSampleData(context),
          ),
        ],
      ),
    );
  }
}

class AdminCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const AdminCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
        ),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
