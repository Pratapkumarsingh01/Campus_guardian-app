import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/api_client.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/loader.dart';
import '../../widgets/success_toast.dart';
import '../../widgets/error_dialog.dart';

class CCTVManagementScreen extends ConsumerStatefulWidget {
  const CCTVManagementScreen({super.key});

  @override
  ConsumerState<CCTVManagementScreen> createState() => _CCTVManagementScreenState();
}

class _CCTVManagementScreenState extends ConsumerState<CCTVManagementScreen> {
  List<Map<String, dynamic>> _cameras = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCameras();
  }

  Future<void> _loadCameras() async {
    setState(() => _isLoading = true);
    final user = ref.read(authProvider).user;

    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.get(
        '/cameras/',
        queryParameters: {
          'college_id': user?.collegeId,
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _cameras = List<Map<String, dynamic>>.from(response.data ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testCamera(String cameraId) async {
    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.post('/cameras/$cameraId/test');

      if (response.statusCode == 200) {
        final data = response.data;
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Test Result'),
              content: Text(
                data['success']
                    ? 'Camera is working\nLatency: ${data['latency_ms']}ms'
                    : 'Camera test failed: ${data['message']}',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ErrorDialog.show(
          context,
          title: 'Test Error',
          message: 'Failed to test camera',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CCTV Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              // TODO: Add camera screen
            },
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoader()
          : _cameras.isEmpty
              ? const Center(child: Text('No cameras'))
              : RefreshIndicator(
                  onRefresh: _loadCameras,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cameras.length,
                    itemBuilder: (context, index) {
                      final camera = _cameras[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: Icon(
                            camera['enabled'] ? Icons.videocam : Icons.videocam_off,
                            color: camera['enabled'] ? Colors.green : Colors.grey,
                          ),
                          title: Text(camera['name'] ?? ''),
                          subtitle: Text(
                            camera['enabled'] ? 'Online' : 'Offline',
                          ),
                          trailing: AppButton(
                            text: 'Test',
                            onPressed: () => _testCamera(camera['id']),
                            isOutlined: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

