import '../../../core/network/api_client.dart';
import 'health_metric.dart';

class HealthApiClient {
  HealthApiClient({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<List<HealthMetric>> getRecentMetrics(
    int userId, {
    int limit = 10,
    String? profileId,
  }) async {
    final path = '/metrics/recent?user_id=$userId&limit=$limit${profileId != null ? '&profile_id=$profileId' : ''}';
    final response = await _apiClient.get(path);
    final data = response as List<dynamic>;
    return data.map((json) => HealthMetric.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<HealthMetric?> getLatestHeartRate(int userId, {String? profileId}) async {
    final metrics = await getRecentMetrics(userId, limit: 1, profileId: profileId);
    final heartRateMetrics = metrics.where((m) => m.metricType == HealthMetricType.heartRate);
    if (heartRateMetrics.isEmpty) {
      return null;
    }
    return heartRateMetrics.first;
  }
}
