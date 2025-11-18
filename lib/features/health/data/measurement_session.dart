import 'package:flutter/foundation.dart';

enum MeasurementSessionStatus { active, completed, timeout }

@immutable
class MeasurementSession {
  const MeasurementSession({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.profileName,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
    this.deviceId,
    this.stoppedAt,
    this.notes,
  });

  final String id;
  final int userId;
  final String profileId;
  final String profileName;
  final MeasurementSessionStatus status;
  final DateTime expiresAt;
  final DateTime createdAt;
  final DateTime? stoppedAt;
  final String? deviceId;
  final String? notes;

  factory MeasurementSession.fromJson(Map<String, dynamic> json) {
    return MeasurementSession(
      id: json['id'] as String,
      userId: json['user_id'] as int,
      profileId: json['profile_id'] as String,
      profileName: json['profile_name'] as String,
      status: _statusFromString(json['status'] as String?),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      stoppedAt: json['stopped_at'] != null
          ? DateTime.parse(json['stopped_at'] as String)
          : null,
      deviceId: json['device_id'] as String?,
      notes: json['notes'] as String?,
    );
  }

  static MeasurementSessionStatus _statusFromString(String? value) {
    switch (value) {
      case 'completed':
        return MeasurementSessionStatus.completed;
      case 'timeout':
        return MeasurementSessionStatus.timeout;
      default:
        return MeasurementSessionStatus.active;
    }
  }
}
