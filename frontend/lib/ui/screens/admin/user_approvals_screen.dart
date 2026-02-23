import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/api_client.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/loader.dart';
import '../../widgets/success_toast.dart';

class UserApprovalsScreen extends ConsumerStatefulWidget {
  const UserApprovalsScreen({super.key});

  @override
  ConsumerState<UserApprovalsScreen> createState() => _UserApprovalsScreenState();
}

class _UserApprovalsScreenState extends ConsumerState<UserApprovalsScreen> {
  List<Map<String, dynamic>> _pendingUsers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingUsers();
  }

  Future<void> _loadPendingUsers() async {
    setState(() => _isLoading = true);
    final user = ref.read(authProvider).user;

    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.get(
        '/users/',
        queryParameters: {
          'college_id': user?.collegeId,
          'status': 'pending',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _pendingUsers = List<Map<String, dynamic>>.from(response.data ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print('Error loading users: $e');
    }
  }

  Future<void> _approveUser(String userId) async {
    try {
      final apiClient = ApiClient();
      await apiClient.dio.post('/users/$userId/approve');
      _loadPendingUsers();
      if (mounted) {
        SuccessToast.show(context, message: 'User approved');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Approvals'),
      ),
      body: _isLoading
          ? const AppLoader()
          : _pendingUsers.isEmpty
              ? const Center(child: Text('No pending approvals'))
              : RefreshIndicator(
                  onRefresh: _loadPendingUsers,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _pendingUsers.length,
                    itemBuilder: (context, index) {
                      final user = _pendingUsers[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(user['name'][0].toUpperCase()),
                          ),
                          title: Text(user['name'] ?? ''),
                          subtitle: Text('${user['email']} • ${user['role']}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppButton(
                                text: 'Approve',
                                onPressed: () => _approveUser(user['id']),
                                backgroundColor: Colors.green,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

