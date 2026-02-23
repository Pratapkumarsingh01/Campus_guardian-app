import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/incident_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/loader.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadIncidents();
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

  Future<void> _loadIncidents() async {
    final user = ref.read(authProvider).user;
    if (user?.collegeId == null) return;

    try {
      final incidentsAsync = ref.read(
        incidentsProvider({
          'collegeId': user!.collegeId!,
          'limit': 100,
        }),
      );

      incidentsAsync.whenData((incidents) {
        final markers = <Marker>{};

        for (var incident in incidents) {
          final coords = incident.location.coordinates;
          if (coords.length >= 2) {
            markers.add(
              Marker(
                markerId: MarkerId(incident.id),
                position: LatLng(coords[1], coords[0]),
                infoWindow: InfoWindow(
                  title: incident.category.toUpperCase(),
                  snippet: incident.description,
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  _getSeverityHue(incident.severity),
                ),
              ),
            );
          }
        }

        if (mounted) {
          setState(() => _markers = markers);
        }
      });
    } catch (e) {
      print('Error loading incidents: $e');
    }
  }

  double _getSeverityHue(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return BitmapDescriptor.hueRed;
      case 'high':
        return BitmapDescriptor.hueOrange;
      case 'medium':
        return BitmapDescriptor.hueYellow;
      case 'low':
        return BitmapDescriptor.hueGreen;
      default:
        return BitmapDescriptor.hueBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Incident Map'),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _currentPosition != null
                  ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                  : const LatLng(28.6139, 77.2090),
              zoom: 15,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
            },
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            onTap: (LatLng position) {
              // Find incident at tapped location
              for (var marker in _markers) {
                final markerPos = marker.position;
                final distance = Geolocator.distanceBetween(
                  position.latitude,
                  position.longitude,
                  markerPos.latitude,
                  markerPos.longitude,
                );
                if (distance < 50) {
                  // TODO: Navigate to incident detail
                  break;
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

