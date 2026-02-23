import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../providers/incident_provider.dart';
import '../../../services/incident_service.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/timeline_widget.dart';
import '../../widgets/media_preview_widget.dart';
import '../../widgets/loader.dart';
import '../../widgets/success_toast.dart';
import '../../widgets/error_dialog.dart';
import 'dart:io';

class WardenIncidentDetailScreen extends ConsumerStatefulWidget {
  final String incidentId;

  const WardenIncidentDetailScreen({
    super.key,
    required this.incidentId,
  });

  @override
  ConsumerState<WardenIncidentDetailScreen> createState() => _WardenIncidentDetailScreenState();
}

class _WardenIncidentDetailScreenState extends ConsumerState<WardenIncidentDetailScreen> {
  final _picker = ImagePicker();
  bool _isProcessing = false;

  Future<void> _acknowledgeIncident() async {
    setState(() => _isProcessing = true);
    try {
      final service = IncidentService();
      await service.acknowledgeIncident(widget.incidentId);
      ref.invalidate(incidentProvider(widget.incidentId));
      if (mounted) {
        SuccessToast.show(context, message: 'Incident acknowledged');
      }
    } catch (e) {
      if (mounted) {
        ErrorDialog.show(
          context,
          title: 'Error',
          message: 'Failed to acknowledge incident',
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _closeIncident() async {
    setState(() => _isProcessing = true);
    try {
      final service = IncidentService();
      await service.closeIncident(widget.incidentId);
      ref.invalidate(incidentProvider(widget.incidentId));
      if (mounted) {
        SuccessToast.show(context, message: 'Incident closed');
      }
    } catch (e) {
      if (mounted) {
        ErrorDialog.show(
          context,
          title: 'Error',
          message: 'Failed to close incident',
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _uploadEvidence() async {
    try {
      final image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() => _isProcessing = true);
        final service = IncidentService();
        await service.uploadMedia(widget.incidentId, File(image.path));
        ref.invalidate(incidentProvider(widget.incidentId));
        if (mounted) {
          SuccessToast.show(context, message: 'Evidence uploaded');
        }
        setState(() => _isProcessing = false);
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      if (mounted) {
        ErrorDialog.show(
          context,
          title: 'Error',
          message: 'Failed to upload evidence',
        );
      }
    }
  }

  void _navigateToLocation() {
    // TODO: Open map with incident location
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Opening map...')),
    );
  }

  void _requestBackup() {
    // TODO: Send backup request
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Backup requested')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final incidentAsync = ref.watch(incidentProvider(widget.incidentId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Incident Details'),
      ),
      body: incidentAsync.when(
        data: (incident) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Card(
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
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ),
                          SeverityBadge(severity: incident.severity),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Status: ${incident.status.toUpperCase()}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Description
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(incident.description),
              const SizedBox(height: 16),

              // AI Summary
              if (incident.aiResult != null) ...[
                Card(
                  color: Colors.yellow.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.psychology, color: Colors.orange),
                            SizedBox(width: 8),
                            Text(
                              'AI Analysis',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (incident.aiResult!.explanation != null)
                          Text(incident.aiResult!.explanation!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Media
              if (incident.media.isNotEmpty) ...[
                const Text(
                  'Media',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                MediaPreviewWidget(media: incident.media),
                const SizedBox(height: 16),
              ],

              // Timeline
              const Text(
                'Timeline',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TimelineWidget(events: incident.timelineEvents),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              if (incident.status != 'closed') ...[
                AppButton(
                  text: 'Acknowledge',
                  icon: Icons.check_circle,
                  onPressed: _isProcessing ? null : _acknowledgeIncident,
                  isLoading: _isProcessing,
                ),
                const SizedBox(height: 12),
                AppButton(
                  text: 'Mark Safe',
                  icon: Icons.verified,
                  onPressed: _isProcessing ? null : _closeIncident,
                  isLoading: _isProcessing,
                  backgroundColor: Colors.green,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        text: 'Request Backup',
                        icon: Icons.support_agent,
                        onPressed: _requestBackup,
                        isOutlined: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        text: 'Navigate',
                        icon: Icons.navigation,
                        onPressed: _navigateToLocation,
                        isOutlined: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppButton(
                  text: 'Upload Evidence',
                  icon: Icons.upload_file,
                  onPressed: _isProcessing ? null : _uploadEvidence,
                  isLoading: _isProcessing,
                  isOutlined: true,
                ),
              ],
            ],
          ),
        ),
        loading: () => const AppLoader(),
        error: (error, stack) => Center(
          child: Text('Error: $error'),
        ),
      ),
    );
  }
}

