import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../widgets/app_button.dart';
import '../../widgets/loader.dart';
import '../../widgets/success_toast.dart';
import '../../../services/api_client.dart';
import '../../../providers/auth_provider.dart';
import 'package:go_router/go_router.dart';
import '../../../models/incident_model.dart';

class SafetyCompanionScreen extends ConsumerStatefulWidget {
  const SafetyCompanionScreen({super.key});

  @override
  ConsumerState<SafetyCompanionScreen> createState() => _SafetyCompanionScreenState();
}

class _SafetyCompanionScreenState extends ConsumerState<SafetyCompanionScreen> {
  GoogleMapController? _mapController;
  bool _isActive = false;
  Position? _currentPosition;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkActiveStatus();
  }

  Future<void> _checkActiveStatus() async {
    // TODO: Check if companion mode is already active
  }

  Future<void> _startCompanion() async {
    setState(() => _isLoading = true);
    final user = ref.read(authProvider).user;

    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.post(
        '/safety-companion/start',
        data: {
          'student_id': user?.id ?? '',
          'duration_minutes': 60,
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _isActive = true;
          _isLoading = false;
        });
        _getCurrentLocation();
        SuccessToast.show(context, message: 'Safety Companion Mode started');
        // TODO: Start background location updates
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _stopCompanion() async {
    setState(() => _isLoading = true);

    try {
      final apiClient = ApiClient();
      await apiClient.dio.post('/safety-companion/end');

      setState(() {
        _isActive = false;
        _isLoading = false;
      });
      SuccessToast.show(context, message: 'Safety Companion Mode stopped');
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      setState(() => _currentPosition = position);
      _mapController?.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(position.latitude, position.longitude),
        ),
      );
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Companion'),
      ),
      body: Stack(
        children: [
          // Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _currentPosition != null
                  ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                  : const LatLng(28.6139, 77.2090), // Default location
              zoom: 15,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              _getCurrentLocation();
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            markers: _currentPosition != null
                ? {
                    Marker(
                      markerId: const MarkerId('current'),
                      position: LatLng(
                        _currentPosition!.latitude,
                        _currentPosition!.longitude,
                      ),
                      infoWindow: const InfoWindow(title: 'Your Location'),
                    ),
                  }
                : {},
          ),

          // Control Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_isActive)
                    AppButton(
                      text: 'Start Safety Companion',
                      icon: Icons.play_arrow,
                      onPressed: _isLoading ? null : _startCompanion,
                      isLoading: _isLoading,
                      width: double.infinity,
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.location_on, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'Safety Companion Active',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      text: 'Stop Sharing',
                      icon: Icons.stop,
                      onPressed: _isLoading ? null : _stopCompanion,
                      isLoading: _isLoading,
                      width: double.infinity,
                      backgroundColor: Colors.red,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

