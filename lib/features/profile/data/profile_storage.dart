import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:ui_healthapp/core/network/api_client.dart';
import 'package:ui_healthapp/core/network/api_endpoints.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';

class ProfileData {
  final String id;
  final String name;
  final String? dateOfBirth;
  final int age;
  final String? gender;
  final String? role;
  final File? avatar;
  final double? height;
  final double? weight;
  final String? avatarUrl;
  final DateTime createdAt;

  ProfileData({
    required this.id,
    required this.name,
    this.dateOfBirth,
    required this.age,
    this.gender,
    this.role,
    this.avatar,
    this.height,
    this.weight,
    this.avatarUrl,
    required this.createdAt,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    return ProfileData(
      id: json['id'] as String,
      name: json['name'] as String,
      dateOfBirth: json['date_of_birth'] as String?,
      age: json['age'] as int? ?? 0,
      gender: json['gender'] as String?,
      role: json['role'] as String?,
      height: (json['height_cm'] as num?)?.toDouble(),
      weight: (json['weight_kg'] as num?)?.toDouble(),
      avatarUrl: json['avatar_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toApiPayload({required int userId}) {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'date_of_birth': dateOfBirth,
      'age': age,
      'gender': gender,
      'role': role,
      'height_cm': height,
      'weight_kg': weight,
      'avatar_url': avatarUrl,
    };
  }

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

class ProfileStorage extends ChangeNotifier {
  static final ProfileStorage _instance = ProfileStorage._internal();
  factory ProfileStorage() => _instance;
  ProfileStorage._internal();

  final ApiClient _apiClient = ApiClient();
  final List<ProfileData> _profiles = [];
  int? _activeUserId;
  bool _isInitialized = false;

  List<ProfileData> getAllProfiles() => List.unmodifiable(_profiles);

  Future<void> initialize({required int userId, bool forceRefresh = false}) async {
    final shouldReload = forceRefresh || !_isInitialized || _activeUserId != userId;
    _activeUserId = userId;
    if (!shouldReload) return;
    final response = await _apiClient.get(
      '${ApiEndpoints.profiles}?user_id=$userId',
    ) as List<dynamic>;
    _profiles
      ..clear()
      ..addAll(response.map((item) => ProfileData.fromJson(item as Map<String, dynamic>)));
    _isInitialized = true;
    notifyListeners();
  }

  Future<ProfileData> addProfile(ProfileData profile) async {
    _ensureUser();
    final response = await _apiClient.post(
      ApiEndpoints.profiles,
      data: profile.toApiPayload(userId: _activeUserId!),
    ) as Map<String, dynamic>;
    final created = ProfileData.fromJson(response);
    _profiles.add(created);
    notifyListeners();
    return created;
  }

  Future<ProfileData> updateProfile(ProfileData updatedProfile) async {
    _ensureUser();
    final response = await _apiClient.put(
      '${ApiEndpoints.profiles}/${updatedProfile.id}',
      data: updatedProfile.toApiPayload(userId: _activeUserId!),
    ) as Map<String, dynamic>;
    final saved = ProfileData.fromJson(response);
    final index = _profiles.indexWhere((p) => p.id == saved.id);
    if (index != -1) {
      _profiles[index] = saved;
    } else {
      _profiles.add(saved);
    }
    notifyListeners();
    return saved;
  }

  Future<void> deleteProfile(String id) async {
    _ensureUser();
    await _apiClient.delete('${ApiEndpoints.profiles}/$id');
    _profiles.removeWhere((profile) => profile.id == id);
    notifyListeners();
  }

  ProfileData? getProfileById(String id) {
    try {
      return _profiles.firstWhere((profile) => profile.id == id);
    } catch (_) {
      return null;
    }
  }

  void clear() {
    _profiles.clear();
    _activeUserId = null;
    _isInitialized = false;
    notifyListeners();
  }

  int get count => _profiles.length;

  bool get isInitialized => _isInitialized;

  void _ensureUser() {
    if (_activeUserId == null) {
      throw ApiException(message: 'No user is active for profile actions');
    }
  }
}
