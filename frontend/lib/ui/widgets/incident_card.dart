import 'package:flutter/material.dart';
import '../../models/incident_model.dart';
import 'severity_badge.dart';
import '../../theme/app_theme.dart';
import 'package:intl/intl.dart';

class IncidentCard extends StatelessWidget {
  final IncidentModel incident;
  final VoidCallback? onTap;

  const IncidentCard({
    super.key,
    required this.incident,
    this.onTap,
  });

  String get _statusColor {
    switch (incident.status.toLowerCase()) {
      case 'reported':
        return 'orange';
      case 'acknowledged':
        return 'blue';
      case 'investigating':
        return 'purple';
      case 'resolved':
        return 'green';
      case 'closed':
        return 'grey';
      default:
        return 'grey';
    }
  }

  IconData get _statusIcon {
    switch (incident.status.toLowerCase()) {
      case 'reported':
        return Icons.report;
      case 'acknowledged':
        return Icons.check_circle_outline;
      case 'investigating':
        return Icons.search;
      case 'resolved':
        return Icons.verified;
      case 'closed':
        return Icons.archive;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      incident.category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  SeverityBadge(severity: incident.severity),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                incident.description,
                style: const TextStyle(
                  fontSize: 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    _statusIcon,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    incident.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    DateFormat('MMM dd, HH:mm').format(incident.createdAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              if (incident.media.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.attach_file, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${incident.media.length} media file(s)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

