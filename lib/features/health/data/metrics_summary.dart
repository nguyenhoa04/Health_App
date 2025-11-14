class MetricsAggregateSummary {
  MetricsAggregateSummary({
    required this.userId,
    required this.totalRecords,
    required this.profilesTracked,
    this.latestRecordedAt,
    this.bmi,
    this.bloodPressure,
    this.heartRate,
  });

  factory MetricsAggregateSummary.fromJson(Map<String, dynamic> json) {
    return MetricsAggregateSummary(
      userId: json['user_id'] as int,
      totalRecords: json['total_records'] as int? ?? 0,
      profilesTracked: json['profiles_tracked'] as int? ?? 0,
      latestRecordedAt: _parseDateTime(json['latest_recorded_at'] as String?),
      bmi: json['bmi'] != null
          ? BmiAggregate.fromJson(json['bmi'] as Map<String, dynamic>)
          : null,
      bloodPressure: json['blood_pressure'] != null
          ? BloodPressureAggregate.fromJson(
              json['blood_pressure'] as Map<String, dynamic>,
            )
          : null,
      heartRate: json['heart_rate'] != null
          ? HeartRateAggregate.fromJson(
              json['heart_rate'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final int userId;
  final int totalRecords;
  final int profilesTracked;
  final DateTime? latestRecordedAt;
  final BmiAggregate? bmi;
  final BloodPressureAggregate? bloodPressure;
  final HeartRateAggregate? heartRate;
}

class BmiAggregate extends MetricAggregateBase {
  BmiAggregate({
    required super.count,
    super.firstRecordedAt,
    super.lastRecordedAt,
    this.averageBmi,
    this.minBmi,
    this.maxBmi,
    this.averageWeightKg,
    this.averageHeightCm,
  });

  factory BmiAggregate.fromJson(Map<String, dynamic> json) {
    return BmiAggregate(
      count: json['count'] as int? ?? 0,
      firstRecordedAt: _parseDateTime(json['first_recorded_at'] as String?),
      lastRecordedAt: _parseDateTime(json['last_recorded_at'] as String?),
      averageBmi: (json['average_bmi'] as num?)?.toDouble(),
      minBmi: (json['min_bmi'] as num?)?.toDouble(),
      maxBmi: (json['max_bmi'] as num?)?.toDouble(),
      averageWeightKg: (json['average_weight_kg'] as num?)?.toDouble(),
      averageHeightCm: (json['average_height_cm'] as num?)?.toDouble(),
    );
  }

  final double? averageBmi;
  final double? minBmi;
  final double? maxBmi;
  final double? averageWeightKg;
  final double? averageHeightCm;
}

class BloodPressureAggregate extends MetricAggregateBase {
  BloodPressureAggregate({
    required super.count,
    super.firstRecordedAt,
    super.lastRecordedAt,
    this.averageSystolic,
    this.averageDiastolic,
    this.maxSystolic,
    this.maxDiastolic,
    this.minSystolic,
    this.minDiastolic,
  });

  factory BloodPressureAggregate.fromJson(Map<String, dynamic> json) {
    return BloodPressureAggregate(
      count: json['count'] as int? ?? 0,
      firstRecordedAt: _parseDateTime(json['first_recorded_at'] as String?),
      lastRecordedAt: _parseDateTime(json['last_recorded_at'] as String?),
      averageSystolic: (json['average_systolic'] as num?)?.toDouble(),
      averageDiastolic: (json['average_diastolic'] as num?)?.toDouble(),
      maxSystolic: json['max_systolic'] as int?,
      maxDiastolic: json['max_diastolic'] as int?,
      minSystolic: json['min_systolic'] as int?,
      minDiastolic: json['min_diastolic'] as int?,
    );
  }

  final double? averageSystolic;
  final double? averageDiastolic;
  final int? maxSystolic;
  final int? maxDiastolic;
  final int? minSystolic;
  final int? minDiastolic;
}

class HeartRateAggregate extends MetricAggregateBase {
  HeartRateAggregate({
    required super.count,
    super.firstRecordedAt,
    super.lastRecordedAt,
    this.averageHeartRate,
    this.maxHeartRate,
    this.minHeartRate,
  });

  factory HeartRateAggregate.fromJson(Map<String, dynamic> json) {
    return HeartRateAggregate(
      count: json['count'] as int? ?? 0,
      firstRecordedAt: _parseDateTime(json['first_recorded_at'] as String?),
      lastRecordedAt: _parseDateTime(json['last_recorded_at'] as String?),
      averageHeartRate: (json['average_heart_rate'] as num?)?.toDouble(),
      maxHeartRate: json['max_heart_rate'] as int?,
      minHeartRate: json['min_heart_rate'] as int?,
    );
  }

  final double? averageHeartRate;
  final int? maxHeartRate;
  final int? minHeartRate;
}

abstract class MetricAggregateBase {
  MetricAggregateBase({
    required this.count,
    this.firstRecordedAt,
    this.lastRecordedAt,
  });

  final int count;
  final DateTime? firstRecordedAt;
  final DateTime? lastRecordedAt;
}

DateTime? _parseDateTime(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}
