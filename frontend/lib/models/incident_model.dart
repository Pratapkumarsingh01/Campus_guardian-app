class IncidentModel {
  final String id;
  final String reporterId;
  final String collegeId;
  final LocationModel location;
  final String category;
  final String description;
  final List<MediaFileModel> media;
  final AIResultModel? aiResult;
  final String severity;
  final String status;
  final String? assignedTo;
  final List<TimelineEventModel> timelineEvents;
  final bool anonymous;
  final DateTime createdAt;
  final DateTime updatedAt;

  IncidentModel({
    required this.id,
    required this.reporterId,
    required this.collegeId,
    required this.location,
    required this.category,
    required this.description,
    this.media = const [],
    this.aiResult,
    required this.severity,
    required this.status,
    this.assignedTo,
    this.timelineEvents = const [],
    this.anonymous = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory IncidentModel.fromJson(Map<String, dynamic> json) {
    return IncidentModel(
      id: json['id'] ?? json['_id'] ?? '',
      reporterId: json['reporter_id'] ?? '',
      collegeId: json['college_id'] ?? '',
      location: LocationModel.fromJson(json['location'] ?? {}),
      category: json['category'] ?? '',
      description: json['description'] ?? '',
      media: (json['media'] as List<dynamic>?)
          ?.map((m) => MediaFileModel.fromJson(m))
          .toList() ?? [],
      aiResult: json['ai_result'] != null
          ? AIResultModel.fromJson(json['ai_result'])
          : null,
      severity: json['severity'] ?? 'medium',
      status: json['status'] ?? 'reported',
      assignedTo: json['assigned_to'],
      timelineEvents: (json['timeline_events'] as List<dynamic>?)
          ?.map((e) => TimelineEventModel.fromJson(e))
          .toList() ?? [],
      anonymous: json['anonymous'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'college_id': collegeId,
      'location': location.toJson(),
      'category': category,
      'description': description,
      'media': media.map((m) => m.toJson()).toList(),
      'ai_result': aiResult?.toJson(),
      'severity': severity,
      'status': status,
      'assigned_to': assignedTo,
      'timeline_events': timelineEvents.map((e) => e.toJson()).toList(),
      'anonymous': anonymous,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class LocationModel {
  final String type;
  final List<double> coordinates; // [longitude, latitude]

  LocationModel({
    this.type = 'Point',
    required this.coordinates,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      type: json['type'] ?? 'Point',
      coordinates: List<double>.from(json['coordinates'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'coordinates': coordinates,
    };
  }
}

class MediaFileModel {
  final String url;
  final String type;
  final String? thumbnail;

  MediaFileModel({
    required this.url,
    required this.type,
    this.thumbnail,
  });

  factory MediaFileModel.fromJson(Map<String, dynamic> json) {
    return MediaFileModel(
      url: json['url'] ?? '',
      type: json['type'] ?? 'image',
      thumbnail: json['thumbnail'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'type': type,
      'thumbnail': thumbnail,
    };
  }
}

class AIResultModel {
  final String? modelVersion;
  final List<Map<String, dynamic>> detections;
  final double? confidence;
  final String? explanation;
  final DateTime? processedAt;

  AIResultModel({
    this.modelVersion,
    this.detections = const [],
    this.confidence,
    this.explanation,
    this.processedAt,
  });

  factory AIResultModel.fromJson(Map<String, dynamic> json) {
    return AIResultModel(
      modelVersion: json['model_version'],
      detections: (json['detections'] as List<dynamic>?)
          ?.map((d) => d as Map<String, dynamic>)
          .toList() ?? [],
      confidence: json['confidence']?.toDouble(),
      explanation: json['explanation'],
      processedAt: json['processed_at'] != null
          ? DateTime.parse(json['processed_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'model_version': modelVersion,
      'detections': detections,
      'confidence': confidence,
      'explanation': explanation,
      'processed_at': processedAt?.toIso8601String(),
    };
  }
}

class TimelineEventModel {
  final String eventType;
  final String description;
  final String userId;
  final String userName;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  TimelineEventModel({
    required this.eventType,
    required this.description,
    required this.userId,
    required this.userName,
    required this.timestamp,
    this.metadata,
  });

  factory TimelineEventModel.fromJson(Map<String, dynamic> json) {
    return TimelineEventModel(
      eventType: json['event_type'] ?? '',
      description: json['description'] ?? '',
      userId: json['user_id'] ?? '',
      userName: json['user_name'] ?? '',
      timestamp: DateTime.parse(json['timestamp']),
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'event_type': eventType,
      'description': description,
      'user_id': userId,
      'user_name': userName,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
    };
  }
}

