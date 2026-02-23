import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../widgets/app_button.dart';
import '../../widgets/loader.dart';
import '../../widgets/success_toast.dart';
import '../../widgets/error_dialog.dart';
import '../../../providers/incident_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../models/incident_model.dart';
import 'dart:io';
import 'package:go_router/go_router.dart';

class ReportIncidentScreen extends ConsumerStatefulWidget {
  const ReportIncidentScreen({super.key});

  @override
  ConsumerState<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends ConsumerState<ReportIncidentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  
  String _selectedCategory = 'theft';
  bool _isAnonymous = false;
  String _selectedSeverity = 'medium';
  List<File> _selectedMedia = [];
  LocationModel? _currentLocation;
  bool _isLoadingLocation = false;

  final List<Map<String, String>> _categories = [
    {'value': 'theft', 'label': 'Theft'},
    {'value': 'assault', 'label': 'Assault'},
    {'value': 'vandalism', 'label': 'Vandalism'},
    {'value': 'trespassing', 'label': 'Trespassing'},
    {'value': 'suspicious_activity', 'label': 'Suspicious Activity'},
    {'value': 'medical_emergency', 'label': 'Medical Emergency'},
    {'value': 'fire', 'label': 'Fire'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLocation = LocationModel(
          coordinates: [position.longitude, position.latitude],
        );
        _isLoadingLocation = false;
      });
    } catch (e) {
      setState(() => _isLoadingLocation = false);
      if (mounted) {
        ErrorDialog.show(
          context,
          title: 'Location Error',
          message: 'Failed to get current location. Please enable location services.',
        );
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() {
          _selectedMedia.add(File(image.path));
        });
      }
    } catch (e) {
      if (mounted) {
        ErrorToast.show(context, message: 'Failed to pick image');
      }
    }
  }

  Future<void> _pickVideo() async {
    try {
      final video = await _picker.pickVideo(source: ImageSource.camera);
      if (video != null) {
        setState(() {
          _selectedMedia.add(File(video.path));
        });
      }
    } catch (e) {
      if (mounted) {
        ErrorToast.show(context, message: 'Failed to pick video');
      }
    }
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (_currentLocation == null) {
      ErrorToast.show(context, message: 'Please wait for location to load');
      return;
    }

    final user = ref.read(authProvider).user;
    if (user?.collegeId == null) {
      ErrorToast.show(context, message: 'College ID not found');
      return;
    }

    // Convert files to media models (simplified - would need upload first)
    final media = <MediaFileModel>[];

    final success = await ref.read(createIncidentProvider.notifier).createIncident(
      collegeId: user!.collegeId!,
      location: _currentLocation!,
      category: _selectedCategory,
      description: _descriptionController.text,
      media: media,
      anonymous: _isAnonymous,
      severity: _selectedSeverity,
    );

      if (mounted) {
        if (success) {
          SuccessToast.show(context, message: 'Incident reported successfully');
          context.pop();
        } else {
        final error = ref.read(createIncidentProvider).error;
        ErrorDialog.show(
          context,
          title: 'Error',
          message: error ?? 'Failed to report incident',
        );
      }
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final createState = ref.watch(createIncidentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Incident'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Category
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category),
                ),
                items: _categories.map((cat) {
                  return DropdownMenuItem(
                    value: cat['value'],
                    child: Text(cat['label']!),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description),
                  hintText: 'Describe what happened...',
                ),
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Severity
              DropdownButtonFormField<String>(
                value: _selectedSeverity,
                decoration: const InputDecoration(
                  labelText: 'Severity',
                  prefixIcon: Icon(Icons.priority_high),
                ),
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                  DropdownMenuItem(value: 'critical', child: Text('Critical')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedSeverity = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Location
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_on),
                          const SizedBox(width: 8),
                          const Text(
                            'Location',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (_isLoadingLocation)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.refresh),
                              onPressed: _getCurrentLocation,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_currentLocation != null)
                        Text(
                          'Lat: ${_currentLocation!.coordinates[1].toStringAsFixed(6)}, '
                          'Lng: ${_currentLocation!.coordinates[0].toStringAsFixed(6)}',
                          style: TextStyle(color: Colors.grey[600]),
                        )
                      else
                        const Text('Getting location...'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Media
              const Text(
                'Media (Optional)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  AppButton(
                    text: 'Take Photo',
                    icon: Icons.camera_alt,
                    onPressed: _pickImage,
                    isOutlined: true,
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    text: 'Record Video',
                    icon: Icons.videocam,
                    onPressed: _pickVideo,
                    isOutlined: true,
                  ),
                ],
              ),
              if (_selectedMedia.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedMedia.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Stack(
                          children: [
                            Image.file(
                              _selectedMedia[index],
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white),
                                onPressed: () {
                                  setState(() {
                                    _selectedMedia.removeAt(index);
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Anonymous toggle
              SwitchListTile(
                title: const Text('Report Anonymously'),
                subtitle: const Text('Your identity will be hidden'),
                value: _isAnonymous,
                onChanged: (value) {
                  setState(() => _isAnonymous = value);
                },
              ),
              const SizedBox(height: 24),

              // Submit button
              AppButton(
                text: 'Submit Report',
                icon: Icons.send,
                onPressed: createState.isLoading ? null : _submitReport,
                isLoading: createState.isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

