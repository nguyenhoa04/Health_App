import 'package:flutter/material.dart';
import '../../../profile/data/profile_storage.dart';
import '../../data/health_record_storage.dart';
import '../widgets/health_metrics_widgets.dart';
import 'add_health_record_screen.dart';

class HealthMetricsScreen extends StatefulWidget {
  const HealthMetricsScreen({super.key});

  @override
  State<HealthMetricsScreen> createState() => _HealthMetricsScreenState();
}

class _HealthMetricsScreenState extends State<HealthMetricsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshData() {
    setState(() {});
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
        onPressed: () => _showAddRecordOptions(),
        backgroundColor: const Color(0xFF4A90E2),
        icon: const Icon(Icons.add),
        label: const Text('Ghi nhận'),
      ),
    );
  }

  Widget _buildRecordList(HealthRecordType type) {
    List<HealthRecord> records = HealthRecordStorage().getRecordsByType(type);
    return HealthRecordList(
      records: records,
      type: type,
      onRefresh: () async {
        _refreshData();
      },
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
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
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
      _refreshData();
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
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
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
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[600],
            ),
          ),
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
            onPressed: () {
              HealthRecordStorage().deleteRecord(record.id);
              Navigator.pop(context);
              _refreshData();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Đã xóa bản ghi'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
