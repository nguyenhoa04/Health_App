class HealthRecord {
  final String id;
  final String profileId;
  final String profileName;
  final DateTime recordDate;
  final HealthRecordType type;
  
  // BMI data
  final double? height;
  final double? weight;
  final double? bmi;
  
  // Blood Pressure data
  final int? systolic;
  final int? diastolic;
  
  // Heart Rate data
  final int? heartRate;
  
  final String? notes;

  HealthRecord({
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

  String get displayValue {
    switch (type) {
      case HealthRecordType.bmi:
        return bmi != null ? '${bmi!.toStringAsFixed(1)}' : 'N/A';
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

enum HealthRecordType {
  bmi,
  bloodPressure,
  heartRate,
}

class HealthRecordStorage {
  static final HealthRecordStorage _instance = HealthRecordStorage._internal();
  factory HealthRecordStorage() => _instance;
  HealthRecordStorage._internal();

  final List<HealthRecord> _records = [];

  List<HealthRecord> getAllRecords() => List.unmodifiable(_records);

  List<HealthRecord> getRecordsByProfile(String profileId) {
    return _records.where((record) => record.profileId == profileId).toList()
      ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
  }

  List<HealthRecord> getRecordsByType(HealthRecordType type) {
    return _records.where((record) => record.type == type).toList()
      ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
  }

  List<HealthRecord> getRecordsByProfileAndType(String profileId, HealthRecordType type) {
    return _records
        .where((record) => record.profileId == profileId && record.type == type)
        .toList()
      ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
  }

  void addRecord(HealthRecord record) {
    _records.add(record);
  }

  void deleteRecord(String id) {
    _records.removeWhere((record) => record.id == id);
  }

  int get count => _records.length;

  HealthRecord? getLatestRecordByProfileAndType(String profileId, HealthRecordType type) {
    final records = getRecordsByProfileAndType(profileId, type);
    return records.isNotEmpty ? records.first : null;
  }
}
