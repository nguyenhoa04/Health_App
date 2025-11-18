import 'package:flutter/foundation.dart';

import 'package:ui_healthapp/core/network/api_client.dart';
import 'package:ui_healthapp/core/network/api_endpoints.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/core/network/realtime_notifications.dart';

class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.profileId,
    required this.profileName,
    required this.recordDate,
    required this.type,
    this.height,
    this.weight,
    this.bmi,
    this.systolic,
    this.diastolic,
    this.heartRate,
    this.notes,
  });

  final String id;
  final String profileId;
  final String profileName;
  final DateTime recordDate;
  final HealthRecordType type;
  final double? height;
  final double? weight;
  final double? bmi;
  final int? systolic;
  final int? diastolic;
  final int? heartRate;
  final String? notes;

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      id: json['id'].toString(),
      profileId: json['profile_id'] as String,
      profileName: json['profile_name'] as String,
      recordDate: DateTime.parse(json['recorded_at'] as String).toLocal(),
      type: HealthRecordTypeX.fromApiValue(json['metric_type'] as String),
      height: (json['height_cm'] as num?)?.toDouble(),
      weight: (json['weight_kg'] as num?)?.toDouble(),
      bmi: (json['bmi'] as num?)?.toDouble(),
      systolic: (json['systolic'] as num?)?.toInt(),
      diastolic: (json['diastolic'] as num?)?.toInt(),
      heartRate: (json['heart_rate'] as num?)?.toInt(),
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toApiPayload({required int userId}) {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'profile_name': profileName,
      'metric_type': type.apiValue,
      'recorded_at': recordDate.toUtc().toIso8601String(),
      'height_cm': height,
      'weight_kg': weight,
      'bmi': bmi,
      'systolic': systolic,
      'diastolic': diastolic,
      'heart_rate': heartRate,
      'notes': notes,
    };
  }

  HealthRecord copyWith({
    String? id,
    DateTime? recordDate,
    double? height,
    double? weight,
    double? bmi,
    int? systolic,
    int? diastolic,
    int? heartRate,
    String? notes,
  }) {
    return HealthRecord(
      id: id ?? this.id,
      profileId: profileId,
      profileName: profileName,
      recordDate: recordDate ?? this.recordDate,
      type: type,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      bmi: bmi ?? this.bmi,
      systolic: systolic ?? this.systolic,
      diastolic: diastolic ?? this.diastolic,
      heartRate: heartRate ?? this.heartRate,
      notes: notes ?? this.notes,
    );
  }

  String get displayValue {
    switch (type) {
      case HealthRecordType.bmi:
        return bmi != null ? bmi!.toStringAsFixed(1) : 'N/A';
      case HealthRecordType.bloodPressure:
        return systolic != null && diastolic != null
            ? '$systolic/$diastolic mmHg'
            : 'N/A';
      case HealthRecordType.heartRate:
        return heartRate != null ? '$heartRate bpm' : 'N/A';
    }
  }

  String get status {
    switch (type) {
      case HealthRecordType.bmi:
        if (bmi == null) return 'Không xác định';
        if (bmi! < 18.5) return 'Thiếu cân';
        if (bmi! < 25) return 'Bình thường';
        if (bmi! < 30) return 'Thừa cân';
        return 'Béo phì';
      case HealthRecordType.bloodPressure:
        if (systolic == null || diastolic == null) return 'Không xác định';
        if (systolic! < 120 && diastolic! < 80) return 'Bình thường';
        if (systolic! < 130 && diastolic! < 80) return 'Hơi cao';
        if (systolic! < 140 || diastolic! < 90) return 'Cao độ 1';
        return 'Cao độ 2';
      case HealthRecordType.heartRate:
        if (heartRate == null) return 'Không xác định';
        if (heartRate! < 60) return 'Thấp';
        if (heartRate! <= 100) return 'Bình thường';
        return 'Cao';
    }
  }
}

enum HealthRecordType { bmi, bloodPressure, heartRate }

extension HealthRecordTypeX on HealthRecordType {
  String get apiValue {
    switch (this) {
      case HealthRecordType.bmi:
        return 'bmi';
      case HealthRecordType.bloodPressure:
        return 'blood_pressure';
      case HealthRecordType.heartRate:
        return 'heart_rate';
    }
  }

  static HealthRecordType fromApiValue(String value) {
    switch (value) {
      case 'bmi':
        return HealthRecordType.bmi;
      case 'blood_pressure':
        return HealthRecordType.bloodPressure;
      case 'heart_rate':
        return HealthRecordType.heartRate;
      default:
        throw ApiException(message: 'Unknown health metric type: $value');
    }
  }
}

class HealthRecordStorage extends ChangeNotifier {
  HealthRecordStorage._internal() {
    _notificationService.addListener(_handleRealtimeEvent);
  }
  static final HealthRecordStorage _instance = HealthRecordStorage._internal();
  factory HealthRecordStorage() => _instance;

  final ApiClient _apiClient = ApiClient();
  final RealtimeNotificationService _notificationService =
      RealtimeNotificationService();
  final List<HealthRecord> _records = [];
  int? _activeUserId;
  bool _isInitialized = false;
  bool _isSyncing = false;

  Future<void> initialize({
    required int userId,
    bool forceRefresh = false,
  }) async {
    final shouldReload =
        forceRefresh || !_isInitialized || _activeUserId != userId;
    _activeUserId = userId;
    if (shouldReload) {
      await _loadRemoteRecords();
      _isInitialized = true;
    }
    if (_activeUserId != null) {
      _notificationService.connect(userId: _activeUserId!);
    }
  }

  Future<void> refresh({String? profileId, bool replaceCache = true}) async {
    _ensureUser();
    await _loadRemoteRecords(
      profileId: profileId,
      replaceCache: replaceCache,
    );
  }

  Future<List<HealthRecord>> fetchRecords({
    String? profileId,
    bool replaceCache = false,
  }) async {
    _ensureUser();
    return _loadRemoteRecords(
      profileId: profileId,
      replaceCache: replaceCache,
    );
  }

  Future<HealthRecord> addRecord(HealthRecord record) async {
    _ensureUser();
    final response =
        await _apiClient.post(
              ApiEndpoints.metrics,
              data: record.toApiPayload(userId: _activeUserId!),
            )
            as Map<String, dynamic>;

    final savedRecord = HealthRecord.fromJson(response);
    _records
      ..removeWhere((element) => element.id == savedRecord.id)
      ..add(savedRecord);
    _sortRecords();
    notifyListeners();
    return savedRecord;
  }

  Future<void> deleteRecord(String id) async {
    _ensureUser();
    await _apiClient.delete('${ApiEndpoints.metrics}/$id');
    _records.removeWhere((record) => record.id == id);
    notifyListeners();
  }

  void clear() {
    _records.clear();
    _activeUserId = null;
    _isInitialized = false;
    _notificationService.disconnect();
    notifyListeners();
  }

  List<HealthRecord> getAllRecords() => List.unmodifiable(_records);

  List<HealthRecord> getRecordsByProfile(String profileId) {
    final records = _records
        .where((record) => record.profileId == profileId)
        .toList();
    records.sort((a, b) => b.recordDate.compareTo(a.recordDate));
    return records;
  }

  List<HealthRecord> getRecordsByType(HealthRecordType type) {
    final records = _records.where((record) => record.type == type).toList();
    records.sort((a, b) => b.recordDate.compareTo(a.recordDate));
    return records;
  }

  List<HealthRecord> getRecordsByProfileAndType(
    String profileId,
    HealthRecordType type,
  ) {
    final records = _records
        .where((record) => record.profileId == profileId && record.type == type)
        .toList();
    records.sort((a, b) => b.recordDate.compareTo(a.recordDate));
    return records;
  }

  int get count => _records.length;

  HealthRecord? getLatestRecordByProfileAndType(
    String profileId,
    HealthRecordType type,
  ) {
    final records = getRecordsByProfileAndType(profileId, type);
    return records.isNotEmpty ? records.first : null;
  }

  Future<List<HealthRecord>> _loadRemoteRecords({
    String? profileId,
    bool replaceCache = true,
  }) async {
    _ensureUser();
    if (_isSyncing) return List<HealthRecord>.unmodifiable(_records);
    _isSyncing = true;
    try {
      final query = StringBuffer(
        '${ApiEndpoints.metrics}?user_id=$_activeUserId',
      );
      if (profileId != null && profileId.isNotEmpty) {
        query.write('&profile_id=$profileId');
      }

      final response = await _apiClient.get(query.toString()) as List<dynamic>;
      final parsed = response
          .map((item) => HealthRecord.fromJson(item as Map<String, dynamic>))
          .toList();

      if (replaceCache) {
        _records
          ..clear()
          ..addAll(parsed);
      } else {
        // Merge fresh data without dropping other profiles' records.
        for (final record in parsed) {
          _records.removeWhere((existing) => existing.id == record.id);
          _records.add(record);
        }
      }

      _sortRecords();
      notifyListeners();
      return parsed;
    } finally {
      _isSyncing = false;
    }
  }

  void _ensureUser() {
    if (_activeUserId == null) {
      throw ApiException(message: 'User session not initialized');
    }
  }

  void _sortRecords() {
    _records.sort((a, b) => b.recordDate.compareTo(a.recordDate));
  }

  void _handleRealtimeEvent(RealtimeNotificationEvent event) {
    if (_activeUserId == null) return;
    final metricData = event.data['metric'];
    if (metricData is! Map<String, dynamic>) return;

    final userIdValue = metricData['user_id'];
    final metricUserId = switch (userIdValue) {
      int value => value,
      num value => value.toInt(),
      _ => int.tryParse(userIdValue?.toString() ?? ''),
    };
    if (metricUserId != _activeUserId) return;

    final record = HealthRecord.fromJson(Map<String, dynamic>.from(metricData));

    switch (event.event) {
      case 'metrics.created':
      case 'metrics.updated':
        _records.removeWhere((element) => element.id == record.id);
        _records.add(record);
        _sortRecords();
        notifyListeners();
        break;
      case 'metrics.deleted':
        final initialLength = _records.length;
        _records.removeWhere((element) => element.id == record.id);
        if (_records.length != initialLength) {
          notifyListeners();
        }
        break;
      default:
        break;
    }
  }
}
