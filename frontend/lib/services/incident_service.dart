import 'api_client.dart';
import '../models/incident_model.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import 'dart:typed_data';

class IncidentService {
  final _apiClient = ApiClient();

  Future<List<IncidentModel>> getIncidents({
    String? collegeId,
    String? status,
    int limit = 100,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/incidents/',
        queryParameters: {
          if (collegeId != null) 'college_id': collegeId,
          if (status != null) 'status': status,
          'limit': limit,
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => IncidentModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching incidents: $e');
      rethrow;
    }
  }

  Future<IncidentModel> getIncidentById(String id) async {
    try {
      final response = await _apiClient.dio.get('/incidents/$id');
      if (response.statusCode == 200) {
        return IncidentModel.fromJson(response.data);
      }
      throw Exception('Failed to fetch incident');
    } catch (e) {
      print('Error fetching incident: $e');
      rethrow;
    }
  }

  Future<IncidentModel> createIncident({
    required String collegeId,
    required LocationModel location,
    required String category,
    required String description,
    List<MediaFileModel> media = const [],
    bool anonymous = false,
    String severity = 'medium',
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/incidents/',
        data: {
          'college_id': collegeId,
          'location': location.toJson(),
          'category': category,
          'description': description,
          'media': media.map((m) => m.toJson()).toList(),
          'anonymous': anonymous,
          'severity': severity,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return IncidentModel.fromJson(response.data);
      }
      throw Exception('Failed to create incident');
    } catch (e) {
      print('Error creating incident: $e');
      rethrow;
    }
  }

  Future<IncidentModel> acknowledgeIncident(
    String incidentId, {
    String? notes,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/incidents/$incidentId/acknowledge',
        data: {'notes': notes},
      );

      if (response.statusCode == 200) {
        return IncidentModel.fromJson(response.data);
      }
      throw Exception('Failed to acknowledge incident');
    } catch (e) {
      print('Error acknowledging incident: $e');
      rethrow;
    }
  }

  Future<IncidentModel> closeIncident(String incidentId) async {
    try {
      final response = await _apiClient.dio.post(
        '/incidents/$incidentId/close',
      );

      if (response.statusCode == 200) {
        return IncidentModel.fromJson(response.data);
      }
      throw Exception('Failed to close incident');
    } catch (e) {
      print('Error closing incident: $e');
      rethrow;
    }
  }

  Future<String> uploadMedia(String incidentId, File file) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: file.path.split('/').last,
        ),
      });

      final response = await _apiClient.dio.post(
        '/incidents/$incidentId/upload-media',
        data: formData,
      );

      if (response.statusCode == 200) {
        return response.data['url'] as String;
      }
      throw Exception('Failed to upload media');
    } catch (e) {
      print('Error uploading media: $e');
      rethrow;
    }
  }

  Future<Uint8List> getIncidentPDF(String incidentId) async {
    try {
      final response = await _apiClient.dio.get(
        '/incidents/$incidentId/pdf',
        options: Options(responseType: ResponseType.bytes),
      );

      if (response.statusCode == 200) {
        return response.data as Uint8List;
      }
      throw Exception('Failed to generate PDF');
    } catch (e) {
      print('Error generating PDF: $e');
      rethrow;
    }
  }
}

