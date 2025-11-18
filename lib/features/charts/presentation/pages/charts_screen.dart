import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';

import '../../../profile/data/profile_storage.dart';
import '../../../health/data/health_record_storage.dart';
import '../widgets/charts_widgets.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  ProfileData? _selectedProfile;
  String _selectedPeriod = '7 ngày';
  late final HealthRecordStorage _storage;
  late final GetCachedUserUseCase _getCachedUserUseCase;
  bool _isLoadingProfiles = true;

  final List<String> _periods = ['7 ngày', '30 ngày', '3 tháng'];

  @override
  void initState() {
    super.initState();
    _storage = HealthRecordStorage();
    _storage.addListener(_handleStorageChanged);
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    try {
      final user = await _getCachedUserUseCase();
      if (user != null) {
        await ProfileStorage().initialize(userId: user.id);
        final profiles = ProfileStorage().getAllProfiles();
        if (profiles.isNotEmpty) {
          _selectedProfile = profiles.first;
        }
      }
    } catch (_) {
      _showMessage('Không thể tải hồ sơ thành viên.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProfiles = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _storage.removeListener(_handleStorageChanged);
    super.dispose();
  }

  void _handleStorageChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    List<ProfileData> profiles = ProfileStorage().getAllProfiles();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4A90E2),
        foregroundColor: Colors.white,
        title: const Text(
          'Biểu đồ theo dõi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshRecords,
          ),
        ],
        centerTitle: true,
        elevation: 0,
      ),
      body: _isLoadingProfiles
          ? const Center(child: CircularProgressIndicator())
          : profiles.isEmpty
              ? const ChartsEmptyState()
              : Column(
              children: [
                ChartsFilterSection(
                  profiles: profiles,
                  selectedProfile: _selectedProfile,
                  periods: _periods,
                  selectedPeriod: _selectedPeriod,
                  onProfileChanged: (value) {
                    setState(() {
                      _selectedProfile = value;
                    });
                  },
                  onPeriodChanged: (period) {
                    setState(() {
                      _selectedPeriod = period;
                    });
                  },
                ),
                Expanded(
                  child: _selectedProfile == null
                      ? const NoProfileSelectedState()
                      : _buildAllChartsScrollable(),
                ),
              ],
            ),
    );
  }

  // PHẦN MỚI: Hiển thị tất cả biểu đồ trong 1 màn hình có thể scroll
  Widget _buildAllChartsScrollable() {
    // Lấy dữ liệu cho cả 3 loại
    List<HealthRecord> bmiRecords = _storage
        .getRecordsByProfileAndType(_selectedProfile!.id, HealthRecordType.bmi)
        .take(10)
        .toList()
        .reversed
        .toList();

    List<HealthRecord> bpRecords = _storage
        .getRecordsByProfileAndType(
          _selectedProfile!.id,
          HealthRecordType.bloodPressure,
        )
        .take(10)
        .toList()
        .reversed
        .toList();

    List<HealthRecord> hrRecords = _storage
        .getRecordsByProfileAndType(
          _selectedProfile!.id,
          HealthRecordType.heartRate,
        )
        .take(10)
        .toList()
        .reversed
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. BMI Chart
          _buildSectionTitle(
            'BMI (Chỉ số khối cơ thể)',
            Icons.scale,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          bmiRecords.isEmpty
              ? _buildNoDataCard('BMI')
              : Column(
                  children: [
                    _buildChartCard(
                      'Xu hướng BMI',
                      _buildLineChart(
                        bmiRecords.map((r) => r.bmi ?? 0).toList(),
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSummaryCard(bmiRecords),
                  ],
                ),

          const SizedBox(height: 24),

          // 2. Blood Pressure Chart
          _buildSectionTitle('Huyết áp', Icons.favorite, Colors.red),
          const SizedBox(height: 12),
          bpRecords.isEmpty
              ? _buildNoDataCard('Huyết áp')
              : Column(
                  children: [
                    _buildChartCard(
                      'Xu hướng huyết áp',
                      _buildDualLineChart(
                        bpRecords
                            .map((r) => (r.systolic ?? 0).toDouble())
                            .toList(),
                        bpRecords
                            .map((r) => (r.diastolic ?? 0).toDouble())
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSummaryCard(bpRecords),
                  ],
                ),

          const SizedBox(height: 24),

          // 3. Heart Rate Chart
          _buildSectionTitle('Nhịp tim', Icons.monitor_heart, Colors.pink),
          const SizedBox(height: 12),
          hrRecords.isEmpty
              ? _buildNoDataCard('Nhịp tim')
              : Column(
                  children: [
                    _buildChartCard(
                      'Xu hướng nhịp tim',
                      _buildLineChart(
                        hrRecords
                            .map((r) => (r.heartRate ?? 0).toDouble())
                            .toList(),
                        Colors.pink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSummaryCard(hrRecords),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2C3E50),
          ),
        ),
      ],
    );
  }

  Widget _buildNoDataCard(String type) {
    return Container(
      padding: const EdgeInsets.all(32),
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
      child: Center(
        child: Column(
          children: [
            Icon(Icons.show_chart, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'Chưa có dữ liệu $type',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(
              'Ghi nhận chỉ số để xem biểu đồ',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3E50),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(height: 200, child: chart),
        ],
      ),
    );
  }

  Widget _buildLineChart(List<double> data, Color color) {
    if (data.isEmpty) return const SizedBox();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey[300], strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                int index = value.toInt();
                if (index >= 0 && index < data.length) {
                  return Text(
                    '${index + 1}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  );
                }
                return const Text('');
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            isCurved: true,
            color: color,
            barWidth: 3,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: color.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDualLineChart(List<double> data1, List<double> data2) {
    if (data1.isEmpty || data2.isEmpty) return const SizedBox();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey[300], strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                int index = value.toInt();
                if (index >= 0 && index < data1.length) {
                  return Text(
                    '${index + 1}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  );
                }
                return const Text('');
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: data1
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            dotData: FlDotData(show: true),
          ),
          LineChartBarData(
            spots: data2
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            isCurved: true,
            color: Colors.blue,
            barWidth: 3,
            dotData: FlDotData(show: true),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(List<HealthRecord> records) {
    if (records.isEmpty) return const SizedBox();

    String latest = records.last.displayValue;
    String trend = records.length >= 2
        ? _calculateTrend(records)
        : 'Chưa đủ dữ liệu';

    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tóm tắt',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2C3E50),
            ),
          ),
          const SizedBox(height: 12),
          _buildSummaryRow('Giá trị mới nhất', latest),
          _buildSummaryRow('Xu hướng', trend),
          _buildSummaryRow('Số lần đo', '${records.length} lần'),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3E50),
            ),
          ),
        ],
      ),
    );
  }

  String _calculateTrend(List<HealthRecord> records) {
    if (records.length < 2) return 'Chưa đủ dữ liệu';

    var first = records.first;
    var last = records.last;

    double? firstValue;
    double? lastValue;

    if (first.type == HealthRecordType.bmi) {
      firstValue = first.bmi;
      lastValue = last.bmi;
    } else if (first.type == HealthRecordType.heartRate) {
      firstValue = first.heartRate?.toDouble();
      lastValue = last.heartRate?.toDouble();
    } else if (first.type == HealthRecordType.bloodPressure) {
      firstValue = first.systolic?.toDouble();
      lastValue = last.systolic?.toDouble();
    }

    if (firstValue == null || lastValue == null) return 'Không xác định';

    if (lastValue > firstValue) {
      return '📈 Tăng';
    } else if (lastValue < firstValue) {
      return '📉 Giảm';
    } else {
      return '➡️ Ổn định';
    }
  }

  Future<void> _refreshRecords() async {
    try {
      await _storage.refresh();
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Không thể làm mới biểu đồ.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
