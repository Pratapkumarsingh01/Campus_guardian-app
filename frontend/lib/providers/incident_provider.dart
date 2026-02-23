import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/incident_model.dart';
import '../services/incident_service.dart';

final incidentServiceProvider = Provider<IncidentService>((ref) {
  return IncidentService();
});

final incidentsProvider = FutureProvider.family<List<IncidentModel>, Map<String, dynamic>>((ref, params) async {
  final service = ref.read(incidentServiceProvider);
  return service.getIncidents(
    collegeId: params['collegeId'],
    status: params['status'],
    limit: params['limit'] ?? 100,
  );
});

final incidentProvider = FutureProvider.family<IncidentModel, String>((ref, incidentId) async {
  final service = ref.read(incidentServiceProvider);
  return service.getIncidentById(incidentId);
});

final createIncidentProvider = StateNotifierProvider<CreateIncidentNotifier, CreateIncidentState>((ref) {
  return CreateIncidentNotifier(ref.read(incidentServiceProvider));
});

class CreateIncidentState {
  final bool isLoading;
  final IncidentModel? incident;
  final String? error;

  CreateIncidentState({
    this.isLoading = false,
    this.incident,
    this.error,
  });

  CreateIncidentState copyWith({
    bool? isLoading,
    IncidentModel? incident,
    String? error,
  }) {
    return CreateIncidentState(
      isLoading: isLoading ?? this.isLoading,
      incident: incident ?? this.incident,
      error: error ?? this.error,
    );
  }
}

class CreateIncidentNotifier extends StateNotifier<CreateIncidentState> {
  final IncidentService _service;

  CreateIncidentNotifier(this._service) : super(CreateIncidentState());

  Future<bool> createIncident({
    required String collegeId,
    required LocationModel location,
    required String category,
    required String description,
    List<MediaFileModel> media = const [],
    bool anonymous = false,
    String severity = 'medium',
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final incident = await _service.createIncident(
        collegeId: collegeId,
        location: location,
        category: category,
        description: description,
        media: media,
        anonymous: anonymous,
        severity: severity,
      );

      state = state.copyWith(
        isLoading: false,
        incident: incident,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  void reset() {
    state = CreateIncidentState();
  }
}

