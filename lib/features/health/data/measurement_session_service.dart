import 'package:ui_healthapp/core/network/api_client.dart';
import 'package:ui_healthapp/core/network/api_endpoints.dart';

import 'measurement_session.dart';

class MeasurementSessionService {
  MeasurementSessionService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<MeasurementSession> startSession({
    required int userId,
    required String profileId,
    required String profileName,
    String? deviceId,
    int durationSeconds = 10,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.measurementSessions,
      data: {
        'user_id': userId,
        'profile_id': profileId,
        'profile_name': profileName,
        'device_id': deviceId,
        'duration_seconds': durationSeconds,
      },
    ) as Map<String, dynamic>;
    return MeasurementSession.fromJson(response);
  }

  Future<MeasurementSession> stopSession(String sessionId) async {
    final response = await _apiClient.post(
      ApiEndpoints.stopMeasurementSession(sessionId),
    ) as Map<String, dynamic>;
    return MeasurementSession.fromJson(response);
  }

  Future<MeasurementSession?> fetchActiveForDevice(String deviceId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.deviceActiveSession(deviceId),
      ) as Map<String, dynamic>;
      return MeasurementSession.fromJson(response);
    } catch (_) {
      return null;
    }
  }
}
