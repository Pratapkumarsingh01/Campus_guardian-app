import 'package:flutter/material.dart';
import '../../../services/api_client.dart';
import '../../widgets/loader.dart';

class CollegeManagementScreen extends StatefulWidget {
  const CollegeManagementScreen({super.key});

  @override
  State<CollegeManagementScreen> createState() => _CollegeManagementScreenState();
}

class _CollegeManagementScreenState extends State<CollegeManagementScreen> {
  List<Map<String, dynamic>> _colleges = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadColleges();
  }

  Future<void> _loadColleges() async {
    setState(() => _isLoading = true);
    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.get('/colleges/');

      if (response.statusCode == 200) {
        setState(() {
          _colleges = List<Map<String, dynamic>>.from(response.data ?? []);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('College Management'),
      ),
      body: _isLoading
          ? const AppLoader()
          : _colleges.isEmpty
              ? const Center(child: Text('No colleges'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _colleges.length,
                  itemBuilder: (context, index) {
                    final college = _colleges[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.school),
                        title: Text(college['name'] ?? ''),
                        subtitle: Text(college['code'] ?? ''),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          // TODO: View college details
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

