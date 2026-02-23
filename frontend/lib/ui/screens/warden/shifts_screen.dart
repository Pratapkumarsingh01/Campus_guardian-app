import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../widgets/app_button.dart';

class ShiftsScreen extends StatelessWidget {
  const ShiftsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Shifts'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Current Shift
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current Shift',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Shift: Morning (8 AM - 4 PM)'),
                  const Text('Status: Active'),
                  const SizedBox(height: 16),
                  AppButton(
                    text: 'End Shift',
                    icon: Icons.stop,
                    onPressed: () {
                      // TODO: End shift
                    },
                    backgroundColor: Colors.red,
                    width: double.infinity,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Upcoming Shifts
          const Text(
            'Upcoming Shifts',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildShiftCard(
            context,
            'Evening Shift',
            '4 PM - 12 AM',
            DateTime.now().add(const Duration(days: 1)),
          ),
          _buildShiftCard(
            context,
            'Night Shift',
            '12 AM - 8 AM',
            DateTime.now().add(const Duration(days: 2)),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCard(
    BuildContext context,
    String title,
    String time,
    DateTime date,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.schedule, color: Colors.blue),
        title: Text(title),
        subtitle: Text('$time • ${DateFormat('MMM dd, yyyy').format(date)}'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

