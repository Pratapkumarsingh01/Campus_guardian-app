import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/api_client.dart';
import '../../widgets/loader.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;

class HeatmapScreen extends ConsumerStatefulWidget {
  const HeatmapScreen({super.key});

  @override
  ConsumerState<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends ConsumerState<HeatmapScreen> {
  GoogleMapController? _mapController;
  String _selectedRange = '24h';
  List<Map<String, dynamic>> _heatmapPoints = [];
  bool _isLoading = false;
  Set<Circle> _circles = {};

  final List<Map<String, String>> _ranges = [
    {'value': '1h', 'label': 'Last Hour'},
    {'value': '24h', 'label': 'Last 24 Hours'},
    {'value': '7d', 'label': 'Last 7 Days'},
    {'value': '30d', 'label': 'Last 30 Days'},
  ];

  @override
  void initState() {
    super.initState();
    _loadHeatmap();
  }

  Future<void> _loadHeatmap() async {
    setState(() => _isLoading = true);
    final user = ref.read(authProvider).user;

    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.get(
        '/heatmap',
        queryParameters: {
          'college_id': user?.collegeId,
          'range': _selectedRange,
        },
      );

      if (response.statusCode == 200) {
        final points = List<Map<String, dynamic>>.from(response.data['points'] ?? []);
        setState(() {
          _heatmapPoints = points;
          _isLoading = false;
        });
        _updateHeatmapCircles();
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print('Error loading heatmap: $e');
    }
  }

  void _updateHeatmapCircles() {
    final circles = <Circle>{};
    double maxIntensity = 0;

    for (var point in _heatmapPoints) {
      final intensity = (point['intensity'] as num?)?.toDouble() ?? 0.0;
      if (intensity > maxIntensity) maxIntensity = intensity;
    }

    for (var point in _heatmapPoints) {
      final coords = point['location']?['coordinates'] as List?;
      if (coords == null || coords.length < 2) continue;

      final lng = (coords[0] as num).toDouble();
      final lat = (coords[1] as num).toDouble();
      final intensity = (point['intensity'] as num?)?.toDouble() ?? 0.0;

      // Normalize intensity to 0-1
      final normalizedIntensity = maxIntensity > 0 ? intensity / maxIntensity : 0.0;

      // Color gradient: green (low) -> yellow -> red (high)
      Color circleColor;
      if (normalizedIntensity < 0.33) {
        circleColor = Colors.green.withOpacity(0.3);
      } else if (normalizedIntensity < 0.66) {
        circleColor = Colors.yellow.withOpacity(0.4);
      } else {
        circleColor = Colors.red.withOpacity(0.5);
      }

      circles.add(
        Circle(
          circleId: CircleId('${lat}_${lng}'),
          center: LatLng(lat, lng),
          radius: math.min(150.0, math.max(50.0, 50 + (normalizedIntensity * 100))),
          fillColor: circleColor,
          strokeColor: circleColor,
          strokeWidth: 2,
        ),
      );
    }

    setState(() => _circles = circles);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Heatmap'),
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
            mapType: MapType.normal,
          ),

          // Range Selector
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    const Text('Time Range: '),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _selectedRange,
                        isExpanded: true,
                        items: _ranges.map((range) {
                          return DropdownMenuItem(
                            value: range['value'],
                            child: Text(range['label']!),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedRange = value);
                            _loadHeatmap();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Legend
          Positioned(
            bottom: 16,
            left: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Intensity',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildLegendItem(Colors.green, 'Low'),
                    _buildLegendItem(Colors.yellow, 'Medium'),
                    _buildLegendItem(Colors.red, 'High'),
                  ],
                ),
              ),
            ),
          ),

          if (_isLoading)
            const Center(
              child: AppLoader(message: 'Loading heatmap...'),
            ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

