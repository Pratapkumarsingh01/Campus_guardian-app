import 'package:flutter/material.dart';
import '../../../services/api_client.dart';
import '../../widgets/app_button.dart';
import '../../widgets/loader.dart';
import '../../widgets/success_toast.dart';

class CollegeApprovalScreen extends StatefulWidget {
  const CollegeApprovalScreen({super.key});

  @override
  State<CollegeApprovalScreen> createState() => _CollegeApprovalScreenState();
}

class _CollegeApprovalScreenState extends State<CollegeApprovalScreen> {
  List<Map<String, dynamic>> _pendingAdmins = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingAdmins();
  }

  Future<void> _loadPendingAdmins() async {
    setState(() => _isLoading = true);
    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.get(
        '/users/',
        queryParameters: {'role': 'admin', 'status': 'pending'},
      );

      if (response.statusCode == 200) {
        setState(() {
          _pendingAdmins = List<Map<String, dynamic>>.from(response.data ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveAdmin(String userId) async {
    try {
      final apiClient = ApiClient();
      await apiClient.dio.post('/users/$userId/approve');
      _loadPendingAdmins();
      if (mounted) {
        SuccessToast.show(context, message: 'Admin approved');
      }
    } catch (e) {
      // Error handling
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('College Admin Approvals'),
      ),
      body: _isLoading
          ? const AppLoader()
          : _pendingAdmins.isEmpty
              ? const Center(child: Text('No pending approvals'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _pendingAdmins.length,
                  itemBuilder: (context, index) {
                    final admin = _pendingAdmins[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(admin['name'][0].toUpperCase()),
                        ),
                        title: Text(admin['name'] ?? ''),
                        subtitle: Text(admin['email'] ?? ''),
                        trailing: AppButton(
                          text: 'Approve',
                          onPressed: () => _approveAdmin(admin['id']),
                          backgroundColor: Colors.green,
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

