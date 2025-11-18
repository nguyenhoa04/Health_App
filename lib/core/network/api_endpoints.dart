class ApiEndpoints {
  const ApiEndpoints._();

  static const String users = '/users';
  static const String login = '/users/login';
  static const String metrics = '/metrics';
  static const String metricsRecent = '/metrics/recent';
  static const String metricsAggregates = '/metrics/aggregates';
  static const String metricsAlerts = '/metrics/alerts';
  static const String measurementSessions = '/metrics/measurement-sessions';
  static const String profiles = '/profiles';

  static String stopMeasurementSession(String sessionId) {
    return '$measurementSessions/$sessionId/stop';
  }

  static String deviceActiveSession(String deviceId) {
    return '/metrics/devices/$deviceId/active-session';
  }
}
