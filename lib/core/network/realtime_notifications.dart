import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'api_config.dart';

typedef NotificationListener = void Function(RealtimeNotificationEvent event);

class RealtimeNotificationEvent {
  RealtimeNotificationEvent({
    required this.event,
    required this.data,
    required this.timestamp,
  });

  final String event;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  factory RealtimeNotificationEvent.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final parsedData = rawData is Map
        ? rawData.cast<String, dynamic>()
        : <String, dynamic>{};
    final timestampValue = json['timestamp'] as String? ?? '';
    DateTime parsedTimestamp;
    try {
      parsedTimestamp = DateTime.parse(timestampValue).toLocal();
    } catch (_) {
      parsedTimestamp = DateTime.now();
    }

    return RealtimeNotificationEvent(
      event: json['event'] as String? ?? '',
      data: parsedData,
      timestamp: parsedTimestamp,
    );
  }
}

class RealtimeNotificationService {
  RealtimeNotificationService._internal();
  static final RealtimeNotificationService _instance =
      RealtimeNotificationService._internal();
  factory RealtimeNotificationService() => _instance;

  final List<NotificationListener> _listeners = [];
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  int? _userId;

  void addListener(NotificationListener listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  void removeListener(NotificationListener listener) {
    _listeners.remove(listener);
  }

  void connect({required int userId}) {
    if (_userId == userId && _channel != null) {
      return;
    }
    _userId = userId;
    _reconnectTimer?.cancel();
    _startConnection();
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
    _userId = null;
  }

  void _startConnection() {
    final targetUserId = _userId;
    if (targetUserId == null) return;

    final uri = _buildUri(targetUserId);
    _subscription?.cancel();
    _channel?.sink.close();

    _channel = WebSocketChannel.connect(uri);
    _subscription = _channel!.stream.listen(
      _handleMessage,
      onError: (_) => _scheduleReconnect(),
      onDone: _scheduleReconnect,
      cancelOnError: true,
    );
  }

  Uri _buildUri(int userId) {
    final baseUri = Uri.parse(ApiConfig.baseHost);
    final scheme = baseUri.scheme == 'https' ? 'wss' : 'ws';
    final segments = <String>[
      ...baseUri.pathSegments,
      'api',
      'v1',
      'notifications',
      'ws',
      '$userId',
    ].where((segment) => segment.isNotEmpty).toList();

    return Uri(
      scheme: scheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : null,
      pathSegments: segments,
    );
  }

  void _handleMessage(dynamic message) {
    String? payload;
    if (message is String) {
      payload = message;
    } else if (message is List<int>) {
      payload = utf8.decode(message);
    }

    if (payload == null) return;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return;
      final event = RealtimeNotificationEvent.fromJson(decoded);
      if (event.event.isEmpty) return;
      for (final listener in List<NotificationListener>.from(_listeners)) {
        listener(event);
      }
    } catch (_) {
      // Ignore malformed payloads
    }
  }

  void _scheduleReconnect() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
    if (_userId == null) {
      return;
    }
    _reconnectTimer ??= Timer(const Duration(seconds: 5), () {
      _reconnectTimer = null;
      _startConnection();
    });
  }
}
