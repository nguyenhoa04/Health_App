import 'package:ui_healthapp/core/network/api_client.dart';
import 'package:ui_healthapp/core/network/api_endpoints.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/alerts/data/alert_model.dart';

import 'health_record_storage.dart';
import 'metrics_summary.dart';

class HealthInsightsService {
  HealthInsightsService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<List<HealthRecord>> fetchRecentMetrics({
    required int userId,
    int limit = 10,
    String? profileId,
  }) async {
    final path = StringBuffer(ApiEndpoints.metricsRecent)
      ..write('?user_id=$userId&limit=$limit');
    if (profileId != null && profileId.isNotEmpty) {
      path.write('&profile_id=$profileId');
    }

    final response = await _apiClient.get(path.toString()) as List<dynamic>;
    return response
        .map((item) => HealthRecord.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<MetricsAggregateSummary> fetchAggregates({
    required int userId,
  }) async {
    final response =
        await _apiClient.get('${ApiEndpoints.metricsAggregates}?user_id=$userId')
            as Map<String, dynamic>;
    return MetricsAggregateSummary.fromJson(response);
  }

  Future<List<HealthAlert>> fetchServerAlerts({
    required int userId,
    int limit = 20,
    String? profileId,
  }) async {
    final path = StringBuffer(ApiEndpoints.metricsAlerts)
      ..write('?user_id=$userId&limit=$limit');
    if (profileId != null && profileId.isNotEmpty) {
      path.write('&profile_id=$profileId');
    }

    try {
      final response = await _apiClient.get(path.toString()) as List<dynamic>;
      return response
          .map((item) => HealthAlert.fromJson(item as Map<String, dynamic>))
          .toList();
    } on ApiException {
      rethrow;
    }
  }
}
