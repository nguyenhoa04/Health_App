import 'dart:io';

class ProfileData {
  final String id;
  final String name;
  final String dateOfBirth;
  final int age;
  final String gender;
  final String role;
  final File? avatar;
  final double? height;
  final double? weight;
  final DateTime createdAt;

  ProfileData({
    required this.id,
    required this.name,
    required this.dateOfBirth,
    required this.age,
    required this.gender,
    required this.role,
    this.avatar,
    this.height,
    this.weight,
    required this.createdAt,
  });

  // Tính BMI nếu có đủ dữ liệu
  double? get bmi {
    if (height != null && weight != null && height! > 0) {
      double heightInMeters = height! / 100;
      return weight! / (heightInMeters * heightInMeters);
    }
    return null;
  }

  String get bmiStatus {
    if (bmi == null) return 'Chưa có dữ liệu';
    if (bmi! < 18.5) return 'Thiếu cân';
    if (bmi! < 25) return 'Bình thường';
    if (bmi! < 30) return 'Thừa cân';
    return 'Béo phì';
  }
}

class ProfileStorage {
  // Singleton pattern
  static final ProfileStorage _instance = ProfileStorage._internal();
  factory ProfileStorage() => _instance;
  ProfileStorage._internal();

  // Danh sách hồ sơ trong bộ nhớ
  final List<ProfileData> _profiles = [];

  // Lấy tất cả hồ sơ
  List<ProfileData> getAllProfiles() => List.unmodifiable(_profiles);

  // Thêm hồ sơ mới
  void addProfile(ProfileData profile) {
    _profiles.add(profile);
  }

  // Xóa hồ sơ
  void deleteProfile(String id) {
    _profiles.removeWhere((profile) => profile.id == id);
  }

  // Cập nhật hồ sơ
  void updateProfile(ProfileData updatedProfile) {
    int index = _profiles.indexWhere((p) => p.id == updatedProfile.id);
    if (index != -1) {
      _profiles[index] = updatedProfile;
    }
  }

  // Tìm hồ sơ theo ID
  ProfileData? getProfileById(String id) {
    try {
      return _profiles.firstWhere((profile) => profile.id == id);
    } catch (e) {
      return null;
    }
  }

  // Đếm số lượng hồ sơ
  int get count => _profiles.length;
}
