import 'package:flutter/material.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';

import '../../../profile/data/profile_storage.dart';
import '../../data/health_record_storage.dart';
import '../widgets/add_health_record_widgets.dart';

class AddHealthRecordScreen extends StatefulWidget {
  final HealthRecordType type;
  final ProfileData? initialProfile;

  const AddHealthRecordScreen({
    super.key,
    required this.type,
    this.initialProfile,
  });

  @override
  State<AddHealthRecordScreen> createState() => _AddHealthRecordScreenState();
}

class _AddHealthRecordScreenState extends State<AddHealthRecordScreen> {
  final _formKey = GlobalKey<FormState>();

  ProfileData? _selectedProfile;
  bool _isSaving = false;
  late final GetCachedUserUseCase _getCachedUserUseCase;
  int? _currentUserId;

  // BMI fields
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  // Blood Pressure fields
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();

  // Heart Rate fields
  final _heartRateController = TextEditingController();

  // Common fields
  final _notesController = TextEditingController();

  double? _calculatedBMI;

  @override
  void initState() {
    super.initState();
    _selectedProfile = widget.initialProfile;
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final user = await _getCachedUserUseCase();
      if (!mounted) return;
      setState(() {
        _currentUserId = user?.id;
      });
      if (user != null) {
        await ProfileStorage().initialize(userId: user.id);
        if (mounted) {
          setState(() {});
        }
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Không thể tải hồ sơ thành viên.', true);
    }
  }

  String _getTypeTitle() {
    switch (widget.type) {
      case HealthRecordType.bmi:
        return 'BMI';
      case HealthRecordType.bloodPressure:
        return 'huyết áp';
      case HealthRecordType.heartRate:
        return 'nhịp tim';
    }
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    _heartRateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _calculateBMI() {
    if (_heightController.text.isNotEmpty &&
        _weightController.text.isNotEmpty) {
      double? height = double.tryParse(_heightController.text);
      double? weight = double.tryParse(_weightController.text);

      if (height != null && weight != null && height > 0) {
        setState(() {
          double heightInMeters = height / 100;
          _calculatedBMI = weight / (heightInMeters * heightInMeters);
        });
      }
    }
  }

  Future<void> _saveRecord() async {
    if (_formKey.currentState!.validate()) {
      if (_currentUserId == null) {
        _showMessage('Không tìm thấy tài khoản, vui lòng đăng nhập lại.', true);
        return;
      }
      if (_selectedProfile == null) {
        _showMessage('Vui lòng chọn thành viên', true);
        return;
      }

      setState(() {
        _isSaving = true;
      });

      String recordId = DateTime.now().millisecondsSinceEpoch.toString();

      HealthRecord newRecord;

      switch (widget.type) {
        case HealthRecordType.bmi:
          double height = double.parse(_heightController.text);
          double weight = double.parse(_weightController.text);
          double bmi = _calculatedBMI ?? 0;

          newRecord = HealthRecord(
            id: recordId,
            profileId: _selectedProfile!.id,
            profileName: _selectedProfile!.name,
            recordDate: DateTime.now(),
            type: HealthRecordType.bmi,
            height: height,
            weight: weight,
            bmi: bmi,
            notes: _notesController.text.isNotEmpty
                ? _notesController.text
                : null,
          );
          break;

        case HealthRecordType.bloodPressure:
          int systolic = int.parse(_systolicController.text);
          int diastolic = int.parse(_diastolicController.text);

          newRecord = HealthRecord(
            id: recordId,
            profileId: _selectedProfile!.id,
            profileName: _selectedProfile!.name,
            recordDate: DateTime.now(),
            type: HealthRecordType.bloodPressure,
            systolic: systolic,
            diastolic: diastolic,
            notes: _notesController.text.isNotEmpty
                ? _notesController.text
                : null,
          );
          break;

        case HealthRecordType.heartRate:
          int heartRate = int.parse(_heartRateController.text);

          newRecord = HealthRecord(
            id: recordId,
            profileId: _selectedProfile!.id,
            profileName: _selectedProfile!.name,
            recordDate: DateTime.now(),
            type: HealthRecordType.heartRate,
            heartRate: heartRate,
            notes: _notesController.text.isNotEmpty
                ? _notesController.text
                : null,
          );
          break;
      }

      try {
        await HealthRecordStorage().addRecord(newRecord);
        if (!mounted) return;
        _showMessage('Đã lưu chỉ số thành công!', false);
        Navigator.pop(context, true);
      } on ApiException catch (error) {
        _showMessage(error.message, true);
      } catch (_) {
        _showMessage('Không thể lưu chỉ số lúc này', true);
      } finally {
        if (mounted) {
          setState(() {
            _isSaving = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<ProfileData> profiles = ProfileStorage().getAllProfiles();
    final selectedProfile = (_selectedProfile != null &&
            profiles.any((profile) => profile.id == _selectedProfile!.id))
        ? _selectedProfile
        : null;
    if (selectedProfile == null && _selectedProfile != null) {
      _selectedProfile = null;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4A90E2),
        foregroundColor: Colors.white,
        title: Text(
          'Ghi nhận ${_getTypeTitle()}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: profiles.isEmpty
          ? _buildEmptyProfileState()
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Chọn thành viên'),
                    const SizedBox(height: 12),
                    HealthProfileSelector(
                      profiles: profiles,
                      selectedProfile: selectedProfile,
                      onChanged: (value) {
                        setState(() {
                          _selectedProfile = value;
                        });
                      },
                    ),

                    const SizedBox(height: 24),

                    _buildSectionTitle('Nhập chỉ số'),
                    const SizedBox(height: 16),

                    if (widget.type == HealthRecordType.bmi)
                      BmiFields(
                        heightController: _heightController,
                        weightController: _weightController,
                        calculatedBmi: _calculatedBMI,
                        onChanged: _calculateBMI,
                        statusBuilder: _getBMIStatus,
                      ),

                    if (widget.type == HealthRecordType.bloodPressure)
                      BloodPressureFields(
                        systolicController: _systolicController,
                        diastolicController: _diastolicController,
                      ),

                    if (widget.type == HealthRecordType.heartRate)
                      HeartRateField(controller: _heartRateController),

                    const SizedBox(height: 24),

                    _buildSectionTitle('Ghi chú (tùy chọn)'),
                    const SizedBox(height: 12),
                    NotesField(controller: _notesController),

                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveRecord,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A90E2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save, color: Colors.white),
                        label: Text(
                          _isSaving ? 'Đang lưu...' : 'Lưu chỉ số',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEmptyProfileState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Chưa có thành viên nào',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Vui lòng thêm thành viên trước',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF2C3E50),
      ),
    );
  }

  String _getBMIStatus(double bmi) {
    if (bmi < 18.5) return 'Thiếu cân';
    if (bmi < 25) return 'Bình thường';
    if (bmi < 30) return 'Thừa cân';
    return 'Béo phì';
  }

  void _showMessage(String message, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }
}
