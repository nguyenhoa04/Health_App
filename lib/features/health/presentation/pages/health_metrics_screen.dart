import 'package:flutter/material.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';

import '../../data/health_record_storage.dart';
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
  bool _isLoading = true;
  bool _isRefreshing = false;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _storage = HealthRecordStorage();
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _storage.addListener(_handleStorageChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _storage.removeListener(_handleStorageChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final user = await _getCachedUserUseCase();
      if (user != null) {
        await _storage.initialize(userId: user.id);
      }
      if (!mounted) return;
      setState(() {
        _currentUserId = user?.id;
        _isLoading = false;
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
    if (mounted && !_isLoading) {
      setState(() {});
    }
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await _storage.refresh();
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
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecordList(HealthRecordType.bmi),
          _buildRecordList(HealthRecordType.bloodPressure),
          _buildRecordList(HealthRecordType.heartRate),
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final records = _storage.getRecordsByType(type);
    return HealthRecordList(
      records: records,
      type: type,
      onRefresh: _handleRefresh,
      onRecordTap: _showRecordDetail,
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
        builder: (context) => AddHealthRecordScreen(type: type),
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
