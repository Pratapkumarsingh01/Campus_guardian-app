import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import '../services/api_client.dart';
import '../models/incident_model.dart';

class OfflineQueueService {
  static const String _queueKey = 'offline_incident_queue';
  static const String _syncStatusKey = 'sync_status';
  
  final ApiClient _apiClient = ApiClient();
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  Timer? _syncTimer;
  
  /// Initialize offline queue service
  Future<void> initialize() async {
    // Check connectivity changes
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (ConnectivityResult result) {
        if (result != ConnectivityResult.none) {
          _syncQueue();
        }
      },
    );
    
    // Periodic sync every 30 seconds when online
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _syncQueue();
    });
    
    // Initial sync
    _syncQueue();
  }
  
  /// Add incident to offline queue
  Future<String> queueIncident(Map<String, dynamic> incidentData) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = await getQueue();
    
    final queueItem = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'data': incidentData,
      'status': 'queued',
      'created_at': DateTime.now().toIso8601String(),
      'retry_count': 0,
    };
    
    queue.add(queueItem);
    await prefs.setString(_queueKey, jsonEncode(queue));
    
    // Try to sync immediately if online
    final connectivityResult = await _connectivity.checkConnectivity();
    if (connectivityResult != ConnectivityResult.none) {
      _syncQueue();
    }
    
    return queueItem['id'] as String;
  }
  
  /// Get all queued incidents
  Future<List<Map<String, dynamic>>> getQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final queueJson = prefs.getString(_queueKey);
    
    if (queueJson == null) return [];
    
    try {
      final List<dynamic> decoded = jsonDecode(queueJson);
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }
  
  /// Get queue status
  Future<Map<String, dynamic>> getQueueStatus() async {
    final queue = await getQueue();
    final queued = queue.where((item) => item['status'] == 'queued').length;
    final uploading = queue.where((item) => item['status'] == 'uploading').length;
    final failed = queue.where((item) => item['status'] == 'failed').length;
    
    return {
      'total': queue.length,
      'queued': queued,
      'uploading': uploading,
      'failed': failed,
    };
  }
  
  /// Sync queue with backend
  Future<void> _syncQueue() async {
    final connectivityResult = await _connectivity.checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) return;
    
    final queue = await getQueue();
    final pendingItems = queue.where((item) => 
      item['status'] == 'queued' || item['status'] == 'failed'
    ).toList();
    
    if (pendingItems.isEmpty) return;
    
    for (var item in pendingItems) {
      try {
        // Update status to uploading
        await _updateItemStatus(item['id'] as String, 'uploading');
        
        // Send to backend
        final response = await _apiClient.dio.post(
          '/incidents/',
          data: item['data'],
        );
        
        if (response.statusCode == 200 || response.statusCode == 201) {
          // Remove from queue on success
          await _removeFromQueue(item['id'] as String);
        } else {
          await _updateItemStatus(item['id'] as String, 'failed');
          await _incrementRetryCount(item['id'] as String);
        }
      } catch (e) {
        // Mark as failed and increment retry count
        await _updateItemStatus(item['id'] as String, 'failed');
        await _incrementRetryCount(item['id'] as String);
        
        // If retry count exceeds 5, keep in queue but mark as persistent failure
        final retryCount = item['retry_count'] as int;
        if (retryCount >= 5) {
          // Could notify user or log error
          print('Failed to sync incident after 5 retries: ${item['id']}');
        }
      }
    }
  }
  
  /// Update item status in queue
  Future<void> _updateItemStatus(String id, String status) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = await getQueue();
    
    final index = queue.indexWhere((item) => item['id'] == id);
    if (index != -1) {
      queue[index]['status'] = status;
      await prefs.setString(_queueKey, jsonEncode(queue));
    }
  }
  
  /// Increment retry count
  Future<void> _incrementRetryCount(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = await getQueue();
    
    final index = queue.indexWhere((item) => item['id'] == id);
    if (index != -1) {
      queue[index]['retry_count'] = (queue[index]['retry_count'] as int) + 1;
      await prefs.setString(_queueKey, jsonEncode(queue));
    }
  }
  
  /// Remove item from queue
  Future<void> _removeFromQueue(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = await getQueue();
    
    queue.removeWhere((item) => item['id'] == id);
    await prefs.setString(_queueKey, jsonEncode(queue));
  }
  
  /// Clear queue
  Future<void> clearQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }
  
  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _syncTimer?.cancel();
  }
}

