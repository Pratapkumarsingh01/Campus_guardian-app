import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../services/api_client.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/loader.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';

class HeatmapPredictionScreen extends ConsumerStatefulWidget {
  const HeatmapPredictionScreen({super.key});

  @override
  ConsumerState<HeatmapPredictionScreen> createState() => _HeatmapPredictionScreenState();
}

class _HeatmapPredictionScreenState extends ConsumerState<HeatmapPredictionScreen> {
  GoogleMapController? _mapController;
  List<Map<String, dynamic>> _predictions = [];
  bool _isLoading = false;
  Set<Circle> _circles = {};

  @override
  void initState() {
    super.initState();
    _loadPredictions();
  }

  Future<void> _loadPredictions() async {
    setState(() => _isLoading = true);
    final user = ref.read(authProvider).user;

    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.get(
        '/heatmap/predictive',
        queryParameters: {
          'college_id': user?.collegeId,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        setState(() {
          _predictions = List<Map<String, dynamic>>.from(data['predictions'] ?? []);
          _isLoading = false;
        });
        _updateCircles();
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print('Error loading predictions: $e');
    }
  }

  void _updateCircles() {
    final circles = <Circle>{};
    for (var prediction in _predictions) {
      final lat = (prediction['lat'] as num).toDouble();
      final lng = (prediction['lng'] as num).toDouble();
      final intensity = (prediction['predicted_intensity'] as num).toDouble();

      Color circleColor;
      if (intensity < 0.33) {
        circleColor = Colors.green.withOpacity(0.3);
      } else if (intensity < 0.66) {
        circleColor = Colors.yellow.withOpacity(0.4);
      } else {
        circleColor = Colors.red.withOpacity(0.5);
      }

      circles.add(
        Circle(
          circleId: CircleId('${lat}_${lng}'),
          center: LatLng(lat, lng),
          radius: math.min(150.0, math.max(50.0, 50.0 + (intensity * 100.0))),
          fillColor: circleColor,
          strokeColor: circleColor,
        ),
      );
    }
    setState(() => _circles = circles);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Predictive Heatmap'),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(28.6139, 77.2090),
              zoom: 15,
            ),
            onMapCreated: (controller) => _mapController = controller,
            circles: _circles,
          ),
          if (_isLoading)
            const Center(
              child: AppLoader(message: 'Loading predictions...'),
            ),
        ],
      ),
    );
  }
}

