import 'package:flutter/material.dart';

import '../admin_screens/edit_cafe_screen.dart';
import '../navigation/app_navigation.dart';
import '../services/auth_service.dart';
import '../services/canteen_service.dart';
import 'orders_screen.dart';

class CafeManagerDashboardScreen extends StatelessWidget {
  const CafeManagerDashboardScreen({
    super.key,
    required this.cafe,
    required this.cafeName,
  });

  final CafeLocation cafe;
  final String cafeName;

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
        title: Text('$cafeName Manager'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '$cafeName Dashboard',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text('Manage this cafe menu and its incoming orders.'),
          const SizedBox(height: 24),
          _ManagerActionCard(
            icon: Icons.menu_book,
            title: 'Manage Menu',
            subtitle: 'Add or remove items from the $cafeName menu',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EditCafeScreen(cafe: cafe, cafeName: cafeName),
              ),
            ),
          ),
          _ManagerActionCard(
            icon: Icons.receipt_long,
            title: 'Current Orders',
            subtitle: 'Match order tokens and mark orders complete',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CafeOrdersScreen(cafe: cafe, cafeName: cafeName),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManagerActionCard extends StatelessWidget {
  const _ManagerActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, color: theme.colorScheme.primary, size: 32),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
