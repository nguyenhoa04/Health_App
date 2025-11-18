import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';

import '../../data/health_record_storage.dart';
import '../../data/measurement_session.dart';
import '../../data/measurement_session_service.dart';
import '../../../profile/data/profile_storage.dart';
import '../../../profile/presentation/pages/profile_list_screen.dart';
import '../widgets/add_health_record_widgets.dart';
import '../widgets/health_metrics_widgets.dart';
import 'add_health_record_screen.dart';

class HealthMetricsScreen extends StatefulWidget {
  const HealthMetricsScreen({super.key});

  @override
  State<HealthMetricsScreen> createState() => _HealthMetricsScreenState();
}

class _HealthMetricsScreenState extends State<HealthMetricsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final HealthRecordStorage _storage;
  late final GetCachedUserUseCase _getCachedUserUseCase;
  late final MeasurementSessionService _sessionService;
  bool _isLoading = true;
  bool _isRefreshing = false;
  int? _currentUserId;
  ProfileData? _selectedProfile;
  List<ProfileData> _profiles = [];
  List<HealthRecord> _profileRecords = [];
  bool _isProfileLoading = true;
  MeasurementSession? _activeSession;
  int _countdownSeconds = 0;
  Timer? _countdownTimer;
  final String _deviceId = 'esp32-demo';
  final int _sessionDurationSeconds = 10;
  DateTime? _lastMetricsRefresh;
  void _handleTabChanged() {
    if (!_tabController.indexIsChanging && mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChanged);
    _storage = HealthRecordStorage();
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _sessionService = MeasurementSessionService();
    _storage.addListener(_handleStorageChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _storage.removeListener(_handleStorageChanged);
    _countdownTimer?.cancel();
    _tabController.removeListener(_handleTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final user = await _getCachedUserUseCase();
      if (user != null) {
        await _storage.initialize(userId: user.id);
        await ProfileStorage().initialize(userId: user.id);
      }
      final profiles = ProfileStorage().getAllProfiles();
      final selected = profiles.isNotEmpty ? profiles.first : null;
      List<HealthRecord> initialRecords = [];
      if (selected != null) {
        initialRecords = await _storage.fetchRecords(
          profileId: selected.id,
          replaceCache: false,
        );
      }
      if (!mounted) return;
      setState(() {
        _currentUserId = user?.id;
        _profiles = profiles;
        _selectedProfile = selected;
        _profileRecords = initialRecords;
        _isLoading = false;
        _isProfileLoading = false;
      });
    } on ApiException catch (error) {
      _showMessage(error.message, true);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Không thể tải dữ liệu chỉ số.', true);
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleStorageChanged() {
    if (!mounted || _isLoading) return;
    setState(() {
      _profileRecords = _selectedProfile == null
          ? []
          : _storage.getRecordsByProfile(_selectedProfile!.id);
    });
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing || _selectedProfile == null) return;
    setState(() => _isRefreshing = true);
    try {
      await _storage.refresh(
        profileId: _selectedProfile!.id,
        replaceCache: false,
      );
      if (!mounted) return;
      setState(() {
        _profileRecords =
            _storage.getRecordsByProfile(_selectedProfile!.id);
      });
    } on ApiException catch (error) {
      _showMessage(error.message, true);
    } catch (_) {
      _showMessage('Không thể làm mới dữ liệu.', true);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _navigateToProfileSelection() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileListScreen(),
      ),
    );
    final profiles = ProfileStorage().getAllProfiles();
    final selected = profiles.isNotEmpty ? profiles.first : null;
    if (!mounted) return;
    setState(() {
      _profiles = profiles;
      _selectedProfile = selected;
    });
    await _loadProfileRecords();
    _resetSession();
  }

  Future<void> _loadProfileRecords() async {
    if (_selectedProfile == null) {
      if (mounted) {
        setState(() {
          _profileRecords = [];
          _isProfileLoading = false;
        });
      }
      _resetSession();
      return;
    }
    setState(() => _isProfileLoading = true);
    try {
      final records = await _storage.fetchRecords(
        profileId: _selectedProfile!.id,
        replaceCache: false,
      );
      if (!mounted) return;
      setState(() {
        _profileRecords = records;
        _isProfileLoading = false;
      });
    } on ApiException catch (error) {
      _showMessage(error.message, true);
      if (mounted) {
        setState(() => _isProfileLoading = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isProfileLoading = false);
      }
    }
  }

  Future<void> _startMeasurementSession() async {
    if (_currentUserId == null) {
      _showMessage('Vui lòng đăng nhập lại.', true);
      return;
    }
    if (_selectedProfile == null) {
      _showMessage('Chọn thành viên trước khi đo.', true);
      return;
    }
    try {
      final session = await _sessionService.startSession(
        userId: _currentUserId!,
        profileId: _selectedProfile!.id,
        profileName: _selectedProfile!.name,
        deviceId: _deviceId,
        durationSeconds: _sessionDurationSeconds,
      );
      if (!mounted) return;
      setState(() {
        _activeSession = session;
        _countdownSeconds =
            session.expiresAt.difference(DateTime.now()).inSeconds.clamp(0, _sessionDurationSeconds);
      });
      _startCountdown();
    } on ApiException catch (error) {
      _showMessage(error.message, true);
    } catch (_) {
      _showMessage('Không thể bắt đầu phiên đo.', true);
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_countdownSeconds <= 0) {
        timer.cancel();
        await _handleSessionEnd(expired: true);
        return;
      }
      if (_selectedProfile != null) {
        final now = DateTime.now();
        // Periodically refresh metrics during an active session to surface new sensor data
        if (_lastMetricsRefresh == null ||
            now.difference(_lastMetricsRefresh!).inSeconds >= 2) {
          _lastMetricsRefresh = now;
          await _handleRefresh();
        }
      }
      if (mounted) {
        setState(() {
          _countdownSeconds -= 1;
        });
      }
    });
  }

  Future<void> _stopMeasurementSession() async {
    if (_activeSession == null) return;
    try {
      await _sessionService.stopSession(_activeSession!.id);
    } finally {
      await _handleSessionEnd();
    }
  }

  Future<void> _handleSessionEnd({bool expired = false}) async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (mounted) {
      setState(() {
        _activeSession = null;
        _countdownSeconds = 0;
      });
    }
    if (!expired) {
      await _handleRefresh();
    }
  }

  void _resetSession() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (mounted) {
      setState(() {
        _activeSession = null;
        _countdownSeconds = 0;
        _lastMetricsRefresh = null;
      });
    } else {
      _activeSession = null;
      _countdownSeconds = 0;
      _lastMetricsRefresh = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4A90E2),
        foregroundColor: Colors.white,
        title: const Text(
          'Chỉ số sức khỏe',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'BMI'),
            Tab(text: 'Huyết áp'),
            Tab(text: 'Nhịp tim'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _profiles.isEmpty
          ? _buildNoProfilesState()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: HealthProfileSelector(
                          profiles: _profiles,
                          selectedProfile: _selectedProfile,
                          onChanged: (profile) {
                            setState(() {
                              _selectedProfile = profile;
                            });
                            _loadProfileRecords();
                            _resetSession();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      _tabController.index == 2
                          ? ElevatedButton.icon(
                              onPressed: _selectedProfile == null
                                  ? null
                                  : () {
                                      if (_activeSession == null) {
                                        _startMeasurementSession();
                                      } else {
                                        _stopMeasurementSession();
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF6B9D),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                              ),
                              icon: const Icon(Icons.monitor_heart),
                              label: Text(
                                _activeSession == null
                                    ? 'Đo nhịp tim'
                                    : 'Dừng đo',
                                style:
                                    const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed: () => _navigateToProfileSelection(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4A90E2),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                              ),
                              icon: const Icon(Icons.group),
                              label: const Text(
                                'Chọn thành viên',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                    ],
                  ),
                ),
                if (_activeSession != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      color: const Color(0xFFFFF3F7),
                      child: ListTile(
                        leading: const Icon(Icons.timer, color: Color(0xFFFF6B9D)),
                        title: Text(
                          'Phiên đo đang chạy - ${_selectedProfile?.name ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Còn ${_countdownSeconds}s • Session: ${_activeSession!.id}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.stop_circle, color: Colors.red),
                          onPressed: _stopMeasurementSession,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildRecordList(HealthRecordType.bmi),
                      _buildRecordList(HealthRecordType.bloodPressure),
                      _buildRecordList(HealthRecordType.heartRate),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _currentUserId == null
            ? null
            : () => _showAddRecordOptions(),
        backgroundColor: const Color(0xFF4A90E2),
        icon: const Icon(Icons.add),
        label: const Text('Ghi nhận'),
      ),
    );
  }

  Widget _buildRecordList(HealthRecordType type) {
    if (_isLoading || _isProfileLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final records =
        _profileRecords.where((record) => record.type == type).toList();
    return HealthRecordList(
      records: records,
      type: type,
      onRefresh: _handleRefresh,
      onRecordTap: _showRecordDetail,
    );
  }

  Widget _buildNoProfilesState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.family_restroom,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có thành viên nào được tạo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Hãy thêm hồ sơ để bắt đầu theo dõi chỉ số sức khỏe.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileListScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Thêm thành viên'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Hôm nay ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Hôm qua';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void _showAddRecordOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chọn loại chỉ số',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF4A90E2),
                child: Icon(Icons.scale, color: Colors.white),
              ),
              title: const Text('BMI'),
              subtitle: const Text('Chỉ số khối cơ thể'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddRecord(HealthRecordType.bmi);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFF6B9D),
                child: Icon(Icons.favorite, color: Colors.white),
              ),
              title: const Text('Huyết áp'),
              subtitle: const Text('Tâm thu & tâm trương'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddRecord(HealthRecordType.bloodPressure);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF4ECDC4),
                child: Icon(Icons.monitor_heart, color: Colors.white),
              ),
              title: const Text('Nhịp tim'),
              subtitle: const Text('Nhịp tim/phút'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddRecord(HealthRecordType.heartRate);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToAddRecord(HealthRecordType type) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddHealthRecordScreen(
          type: type,
          initialProfile: _selectedProfile,
        ),
      ),
    );

    if (result == true) {
      await _handleRefresh();
    }
  }

  void _showRecordDetail(HealthRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Chi tiết bản ghi',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _buildDetailRow('Người ghi', record.profileName),
            _buildDetailRow('Ngày ghi', _formatDate(record.recordDate)),
            _buildDetailRow('Loại', _getTypeName(record.type)),
            _buildDetailRow('Giá trị', record.displayValue),
            _buildDetailRow('Trạng thái', record.status),

            if (record.type == HealthRecordType.bmi) ...[
              const Divider(height: 32),
              _buildDetailRow('Chiều cao', '${record.height} cm'),
              _buildDetailRow('Cân nặng', '${record.weight} kg'),
            ],

            if (record.notes != null && record.notes!.isNotEmpty) ...[
              const Divider(height: 32),
              _buildDetailRow('Ghi chú', record.notes!),
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _confirmDelete(record);
                },
                icon: const Icon(Icons.delete),
                label: const Text('Xóa bản ghi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 15, color: Colors.grey[600])),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2C3E50),
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  String _getTypeName(HealthRecordType type) {
    switch (type) {
      case HealthRecordType.bmi:
        return 'BMI';
      case HealthRecordType.bloodPressure:
        return 'Huyết áp';
      case HealthRecordType.heartRate:
        return 'Nhịp tim';
    }
  }

  void _confirmDelete(HealthRecord record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa bản ghi'),
        content: const Text('Bạn có chắc muốn xóa bản ghi này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _storage.deleteRecord(record.id);
                if (!mounted) return;
                _showMessage('Đã xóa bản ghi', false);
              } on ApiException catch (error) {
                _showMessage(error.message, true);
              } catch (_) {
                _showMessage('Không thể xóa bản ghi', true);
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }
}
