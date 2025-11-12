import 'package:flutter/material.dart';

import '../../data/alert_model.dart';
import '../../../health/data/health_record_storage.dart';
import '../widgets/alerts_widgets.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<HealthAlert> _allAlerts = [];
  String _selectedFilter = 'Tất cả';

  final List<String> _filters = ['Tất cả', 'Nguy hiểm', 'Cảnh báo'];

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  void _loadAlerts() {
    final allRecords = HealthRecordStorage().getAllRecords();
    setState(() {
      _allAlerts = AlertGenerator.generateAlertsFromRecords(allRecords);
    });
  }

  List<HealthAlert> get _filteredAlerts {
    switch (_selectedFilter) {
      case 'Nguy hiểm':
        return _allAlerts.where((a) => a.level == AlertLevel.danger).toList();
      case 'Cảnh báo':
        return _allAlerts.where((a) => a.level == AlertLevel.warning).toList();
      default:
        return _allAlerts;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dangerCount =
        _allAlerts.where((a) => a.level == AlertLevel.danger).length;
    final warningCount =
        _allAlerts.where((a) => a.level == AlertLevel.warning).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4A90E2),
        foregroundColor: Colors.white,
        title: const Text(
          'Cảnh báo vượt mức',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          AlertsSummaryCard(
            dangerCount: dangerCount,
            warningCount: warningCount,
            totalCount: _allAlerts.length,
          ),
          AlertsFilterSection(
            filters: _filters,
            selectedFilter: _selectedFilter,
            onFilterChanged: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
          ),
          Expanded(
            child: _filteredAlerts.isEmpty
                ? const AlertsEmptyState()
                : AlertsListView(
                    alerts: _filteredAlerts,
                    onRefresh: () async {
                      _loadAlerts();
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
