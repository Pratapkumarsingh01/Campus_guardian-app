import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'app_button.dart';

class CCTVCard extends StatelessWidget {
  final String cameraId;
  final String name;
  final bool enabled;
  final DateTime? lastSeen;
  final VoidCallback? onTest;
  final VoidCallback? onTap;

  const CCTVCard({
    super.key,
    required this.cameraId,
    required this.name,
    required this.enabled,
    this.lastSeen,
    this.onTest,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = enabled && lastSeen != null &&
        DateTime.now().difference(lastSeen!).inMinutes < 5;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    enabled ? Icons.videocam : Icons.videocam_off,
                    color: isOnline ? Colors.green : Colors.grey,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: isOnline ? Colors.green : Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isOnline ? 'Online' : 'Offline',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onTest != null)
                    AppButton(
                      text: 'Test',
                      onPressed: onTest,
                      isOutlined: true,
                    ),
                ],
              ),
              if (lastSeen != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Last seen: ${_formatLastSeen(lastSeen!)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatLastSeen(DateTime lastSeen) {
    final diff = DateTime.now().difference(lastSeen);
    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} minutes ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hours ago';
    } else {
      return '${diff.inDays} days ago';
    }
  }
}

