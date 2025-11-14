import 'package:ui_healthapp/features/health/data/health_record_storage.dart';

enum AlertLevel {
  danger, // Nguy hiểm (đỏ)
  warning, // Cảnh báo (vàng)
  normal, // Bình thường (xanh)
}

class HealthAlert {
  const HealthAlert({
    required this.id,
    required this.profileId,
    required this.profileName,
    required this.type,
    required this.level,
    required this.message,
    required this.recommendation,
    this.value,
    this.systolic,
    this.diastolic,
    this.heartRateValue,
    required this.timestamp,
    this.isRead = false,
  });

  factory HealthAlert.fromJson(Map<String, dynamic> json) {
    final metricType = HealthRecordTypeX.fromApiValue(
      json['metric_type'] as String,
    );
    return HealthAlert(
      id: json['id'].toString(),
      profileId: json['profile_id'] as String,
      profileName: json['profile_name'] as String,
      type: metricType,
      level: _alertLevelFromString(json['level'] as String?),
      message: json['message'] as String? ?? '',
      recommendation: json['recommendation'] as String? ?? '',
      value: (json['value'] as num?)?.toDouble(),
      systolic: json['systolic'] as int?,
      diastolic: json['diastolic'] as int?,
      heartRateValue: json['heart_rate'] as int?,
      timestamp: DateTime.tryParse(json['recorded_at'] as String? ?? '')
              ?.toLocal() ??
          DateTime.now(),
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  final String id;
  final String profileId;
  final String profileName;
  final HealthRecordType type;
  final AlertLevel level;
  final String message;
  final String recommendation;
  final double? value;
  final int? systolic;
  final int? diastolic;
  final int? heartRateValue;
  final DateTime timestamp;
  final bool isRead;

  String get typeLabel {
    switch (type) {
      case HealthRecordType.bmi:
        return 'BMI';
      case HealthRecordType.bloodPressure:
        return 'Huyết áp';
      case HealthRecordType.heartRate:
        return 'Nhịp tim';
    }
  }
}

class AlertGenerator {
  static List<HealthAlert> generateAlertsFromRecords(
    List<HealthRecord> records,
  ) {
    final alerts = <HealthAlert>[];

    for (final record in records) {
      final alert = _checkRecord(record);
      if (alert != null) {
        alerts.add(alert);
      }
    }

    alerts.sort((a, b) {
      if (a.level != b.level) {
        return a.level.index.compareTo(b.level.index);
      }
      return b.timestamp.compareTo(a.timestamp);
    });

    return alerts;
  }

  static HealthAlert? _checkRecord(HealthRecord record) {
    switch (record.type) {
      case HealthRecordType.bmi:
        return _checkBMI(record);
      case HealthRecordType.bloodPressure:
        return _checkBloodPressure(record);
      case HealthRecordType.heartRate:
        return _checkHeartRate(record);
    }
  }

  static HealthAlert? _checkBMI(HealthRecord record) {
    final bmi = record.bmi;
    if (bmi == null) return null;

    if (bmi < 16) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bmi,
        level: AlertLevel.danger,
        message: 'BMI quá thấp: ${bmi.toStringAsFixed(1)}',
        recommendation:
            'Cần gặp bác sĩ ngay. Có nguy cơ suy dinh dưỡng nghiêm trọng.',
        value: bmi,
        timestamp: record.recordDate,
      );
    } else if (bmi < 18.5) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bmi,
        level: AlertLevel.warning,
        message: 'BMI thấp: ${bmi.toStringAsFixed(1)}',
        recommendation:
            'Cần tăng cường dinh dưỡng. Tham khảo chế độ ăn với chuyên gia.',
        value: bmi,
        timestamp: record.recordDate,
      );
    } else if (bmi >= 30) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bmi,
        level: AlertLevel.danger,
        message: 'BMI quá cao: ${bmi.toStringAsFixed(1)}',
        recommendation: 'Nguy cơ béo phì. Cần giảm cân và tập thể dục đều đặn.',
        value: bmi,
        timestamp: record.recordDate,
      );
    } else if (bmi >= 25) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bmi,
        level: AlertLevel.warning,
        message: 'BMI hơi cao: ${bmi.toStringAsFixed(1)}',
        recommendation: 'Cần kiểm soát cân nặng. Tăng cường vận động.',
        value: bmi,
        timestamp: record.recordDate,
      );
    }

    return null;
  }

  static HealthAlert? _checkBloodPressure(HealthRecord record) {
    final systolic = record.systolic;
    final diastolic = record.diastolic;

    if (systolic == null || diastolic == null) return null;

    if (systolic >= 180 || diastolic >= 120) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bloodPressure,
        level: AlertLevel.danger,
        message: 'Huyết áp rất cao: $systolic/$diastolic mmHg',
        recommendation: 'CẤP CỨU! Cần đến bệnh viện ngay lập tức.',
        systolic: systolic,
        diastolic: diastolic,
        timestamp: record.recordDate,
      );
    } else if (systolic >= 140 || diastolic >= 90) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bloodPressure,
        level: AlertLevel.warning,
        message: 'Huyết áp cao: $systolic/$diastolic mmHg',
        recommendation: 'Cần theo dõi và gặp bác sĩ. Giảm muối trong ăn uống.',
        systolic: systolic,
        diastolic: diastolic,
        timestamp: record.recordDate,
      );
    } else if (systolic < 90 || diastolic < 60) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.bloodPressure,
        level: AlertLevel.warning,
        message: 'Huyết áp thấp: $systolic/$diastolic mmHg',
        recommendation:
            'Cần theo dõi. Uống đủ nước và tránh đứng dậy đột ngột.',
        systolic: systolic,
        diastolic: diastolic,
        timestamp: record.recordDate,
      );
    }

    return null;
  }

  static HealthAlert? _checkHeartRate(HealthRecord record) {
    final heartRate = record.heartRate;
    if (heartRate == null) return null;

    if (heartRate < 50) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.heartRate,
        level: AlertLevel.danger,
        message: 'Nhịp tim rất chậm: $heartRate bpm',
        recommendation: 'Cần gặp bác sĩ ngay. Có thể là rối loạn nhịp tim.',
        value: heartRate.toDouble(),
        heartRateValue: heartRate,
        timestamp: record.recordDate,
      );
    } else if (heartRate < 60) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.heartRate,
        level: AlertLevel.warning,
        message: 'Nhịp tim chậm: $heartRate bpm',
        recommendation: 'Theo dõi tiếp. Nếu có triệu chứng khác, gặp bác sĩ.',
        value: heartRate.toDouble(),
        heartRateValue: heartRate,
        timestamp: record.recordDate,
      );
    } else if (heartRate > 120) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.heartRate,
        level: AlertLevel.danger,
        message: 'Nhịp tim rất nhanh: $heartRate bpm',
        recommendation:
            'Cần nghỉ ngơi và gặp bác sĩ. Có thể do stress hoặc vấn đề tim mạch.',
        value: heartRate.toDouble(),
        heartRateValue: heartRate,
        timestamp: record.recordDate,
      );
    } else if (heartRate > 100) {
      return HealthAlert(
        id: record.id,
        profileId: record.profileId,
        profileName: record.profileName,
        type: HealthRecordType.heartRate,
        level: AlertLevel.warning,
        message: 'Nhịp tim hơi nhanh: $heartRate bpm',
        recommendation: 'Cần nghỉ ngơi và giảm stress. Theo dõi tiếp.',
        value: heartRate.toDouble(),
        heartRateValue: heartRate,
        timestamp: record.recordDate,
      );
    }

    return null;
  }
}

AlertLevel _alertLevelFromString(String? raw) {
  switch (raw) {
    case 'danger':
      return AlertLevel.danger;
    case 'normal':
      return AlertLevel.normal;
    case 'warning':
    default:
      return AlertLevel.warning;
  }
}
