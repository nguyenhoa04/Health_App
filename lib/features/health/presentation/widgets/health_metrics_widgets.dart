import 'package:flutter/material.dart';

import '../../data/health_record_storage.dart';

class HealthRecordList extends StatelessWidget {
  const HealthRecordList({
    super.key,
    required this.records,
    required this.type,
    required this.onRefresh,
    required this.onRecordTap,
  });

  final List<HealthRecord> records;
  final HealthRecordType type;
  final Future<void> Function() onRefresh;
  final ValueChanged<HealthRecord> onRecordTap;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return HealthEmptyState(type: type);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: records.length,
        itemBuilder: (context, index) {
          return HealthRecordCard(
            record: records[index],
            onTap: () => onRecordTap(records[index]),
          );
        },
      ),
    );
  }
}

class HealthEmptyState extends StatelessWidget {
  const HealthEmptyState({super.key, required this.type});

  final HealthRecordType type;

  @override
  Widget build(BuildContext context) {
    final message = switch (type) {
      HealthRecordType.bmi => 'Chưa có dữ liệu BMI',
      HealthRecordType.bloodPressure => 'Chưa có dữ liệu huyết áp',
      HealthRecordType.heartRate => 'Chưa có dữ liệu nhịp tim',
    };

    final icon = switch (type) {
      HealthRecordType.bmi => Icons.scale,
      HealthRecordType.bloodPressure => Icons.favorite,
      HealthRecordType.heartRate => Icons.monitor_heart,
    };

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bấm nút \"Ghi nhận\" để thêm dữ liệu',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}

class HealthRecordCard extends StatelessWidget {
  const HealthRecordCard({
    super.key,
    required this.record,
    required this.onTap,
  });

  final HealthRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(record);
    final icon = _iconForType(record.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: statusColor, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.profileName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.displayValue,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              record.status,
                              style: TextStyle(
                                fontSize: 12,
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDate(record.recordDate),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey[400],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _statusColor(HealthRecord record) {
    final status = record.status;
    if (status.contains('Bình thường')) return Colors.green;
    if (status.contains('Thấp') || status.contains('Thiếu cân')) {
      return Colors.orange;
    }
    if (status.contains('Cao') ||
        status.contains('Thừa cân') ||
        status.contains('Béo phì')) {
      return Colors.red;
    }
    return Colors.grey;
  }

  static IconData _iconForType(HealthRecordType type) {
    switch (type) {
      case HealthRecordType.bmi:
        return Icons.scale;
      case HealthRecordType.bloodPressure:
        return Icons.favorite;
      case HealthRecordType.heartRate:
        return Icons.monitor_heart;
    }
  }

  static String _formatDate(DateTime date) {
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
}
