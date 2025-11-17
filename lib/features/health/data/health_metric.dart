import 'package:flutter/foundation.dart';

enum HealthMetricType {
  bmi,
  bloodPressure,
  heartRate,
  unknown,
}

HealthMetricType _metricTypeFromString(String? type) {
  switch (type) {
    case 'bmi':
      return HealthMetricType.bmi;
    case 'blood_pressure':
      return HealthMetricType.bloodPressure;
    case 'heart_rate':
      return HealthMetricType.heartRate;
    default:
      return HealthMetricType.unknown;
  }
}

@immutable
class HealthMetric {
  const HealthMetric({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.profileName,
    required this.metricType,
    required this.recordedAt,
    this.heightCm,
    this.weightKg,
    this.bmi,
    this.systolic,
    this.diastolic,
    this.heartRate,
    this.notes,
  });

  final int id;
  final int userId;
  final String profileId;
  final String profileName;
  final HealthMetricType metricType;
  final DateTime recordedAt;
  final double? heightCm;
  final double? weightKg;
  final double? bmi;
  final int? systolic;
  final int? diastolic;
  final int? heartRate;
  final String? notes;

  factory HealthMetric.fromJson(Map<String, dynamic> json) {
    return HealthMetric(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      profileId: json['profile_id'] as String,
      profileName: json['profile_name'] as String,
      metricType: _metricTypeFromString(json['metric_type'] as String?),
      recordedAt: DateTime.parse(json['recorded_at'] as String),
      heightCm: (json['height_cm'] as num?)?.toDouble(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      bmi: (json['bmi'] as num?)?.toDouble(),
      systolic: json['systolic'] as int?,
      diastolic: json['diastolic'] as int?,
      heartRate: json['heart_rate'] as int?,
      notes: json['notes'] as String?,
    );
  }

  @override
  String toString() {
    return 'HealthMetric(id: $id, userId: $userId, metricType: $metricType, heartRate: $heartRate, recordedAt: $recordedAt)';
  }
}
