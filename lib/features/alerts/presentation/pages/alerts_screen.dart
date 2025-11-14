import 'package:flutter/material.dart';

import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';
import 'package:ui_healthapp/features/health/data/health_insights_service.dart';

import '../../data/alert_model.dart';
import '../widgets/alerts_widgets.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<HealthAlert> _allAlerts = [];
  String _selectedFilter = 'Tất cả';
  bool _isLoading = true;
  late final HealthInsightsService _insightsService;
  late final GetCachedUserUseCase _getCachedUserUseCase;
  int? _userId;

  final List<String> _filters = ['Tất cả', 'Nguy hiểm', 'Cảnh báo'];

  @override
  void initState() {
    super.initState();
    _insightsService = HealthInsightsService();
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final user = await _getCachedUserUseCase();
      if (!mounted) return;
      if (user == null) {
        setState(() => _isLoading = false);
        return;
      }
      _userId = user.id;
      await _loadAlerts();
    } catch (_) {
      if (!mounted) return;
      _showError('Không thể tải cảnh báo từ máy chủ.');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAlerts() async {
    if (_userId == null) return;
    try {
      final alerts = await _insightsService.fetchServerAlerts(
        userId: _userId!,
        limit: 100,
      );
      if (!mounted) return;
      setState(() {
        _allAlerts = alerts;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _showError(error.message);
      setState(() => _isLoading = false);
    } catch (_) {
      if (!mounted) return;
      _showError('Không thể tải dữ liệu cảnh báo.');
      setState(() => _isLoading = false);
    }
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
    final dangerCount = _allAlerts
        .where((a) => a.level == AlertLevel.danger)
        .length;
    final warningCount = _allAlerts
        .where((a) => a.level == AlertLevel.warning)
        .length;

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
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredAlerts.isEmpty
                ? const AlertsEmptyState()
                : AlertsListView(
                    alerts: _filteredAlerts,
                    onRefresh: _loadAlerts,
                  ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
