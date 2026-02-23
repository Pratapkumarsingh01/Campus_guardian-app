import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_theme.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Welcome Card
            Card(
              color: AppTheme.primaryGreen,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Welcome, ${user?.name ?? "Admin"}!',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Stats Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.2,
              children: [
                _buildStatCard('Total Incidents', '24', Icons.warning, Colors.red),
                _buildStatCard('Pending Approvals', '5', Icons.person_add, Colors.orange),
                _buildStatCard('Active Cameras', '12', Icons.videocam, Colors.blue),
                _buildStatCard('Safety Score', '85%', Icons.shield, Colors.green),
              ],
            ),
            const SizedBox(height: 16),

            // Quick Actions
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            _buildActionCard(
              context,
              'User Approvals',
              Icons.people,
              () => context.push('/admin/user-approvals'),
            ),
            _buildActionCard(
              context,
              'CCTV Management',
              Icons.camera_alt,
              () => context.push('/admin/cctv'),
            ),
            _buildActionCard(
              context,
              'View All Incidents',
              Icons.list,
              () => context.push('/admin/incidents'),
            ),
            _buildActionCard(
              context,
              'Heatmap',
              Icons.map,
              () => context.push('/student/heatmap'),
            ),
            _buildActionCard(
              context,
              'Analytics',
              Icons.analytics,
              () => context.push('/admin/analytics'),
            ),

            // ❌ OLD: Icons.broadcast
            // ✅ FIXED: Replace with Icons.campaign
            _buildActionCard(
              context,
              'Broadcast Alert',
              Icons.campaign,
              () => context.push('/admin/broadcast'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
      BuildContext context, String title, IconData icon, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryGreen),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
