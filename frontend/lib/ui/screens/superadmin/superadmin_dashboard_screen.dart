import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';

class SuperAdminDashboardScreen extends ConsumerWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SuperAdmin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.1,
        children: [
          _buildCard(
            context,
            'Colleges',
            Icons.school,
            Colors.blue,
            () => context.push('/superadmin/colleges'),
          ),
          _buildCard(
            context,
            'College Approvals',
            Icons.person_add,
            Colors.green,
            () => context.push('/superadmin/college-approval'),
          ),
          _buildCard(
            context,
            'System Health',
            Icons.monitor_heart,
            Colors.orange,
            () => context.push('/superadmin/monitoring'),
          ),
          _buildCard(
            context,
            'AI Models',
            Icons.psychology,
            Colors.purple,
            () => context.push('/superadmin/model-manager'),
          ),
          _buildCard(
            context,
            'Support Tickets',
            Icons.support_agent,
            Colors.red,
            () {},
          ),
          _buildCard(
            context,
            'Analytics',
            Icons.analytics,
            Colors.teal,
            () {},
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
