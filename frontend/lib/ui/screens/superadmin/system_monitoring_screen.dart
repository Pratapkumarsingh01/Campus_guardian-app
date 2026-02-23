import 'package:flutter/material.dart';

class SystemMonitoringScreen extends StatelessWidget {
  const SystemMonitoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('System Monitoring'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMonitoringCard('Celery Queue Health', 'Healthy', Colors.green),
            _buildMonitoringCard('ML Inference Speed', '120ms avg', Colors.blue),
            _buildMonitoringCard('API Performance', '45ms avg', Colors.orange),
            _buildMonitoringCard('Error Logs', '0 errors (last 24h)', Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildMonitoringCard(String title, String value, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(Icons.monitor_heart, color: color),
        title: Text(title),
        trailing: Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}

