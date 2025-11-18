import 'package:flutter/material.dart';

import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/core/router/app_routes.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/sign_out_usecase.dart';

import '../../../alerts/data/alert_model.dart';
import '../../../alerts/presentation/pages/alerts_screen.dart';
import '../../../alerts/presentation/widgets/alerts_widgets.dart'
    show AlertCard;
import '../../../charts/presentation/pages/charts_screen.dart';
import '../../../health/data/health_insights_service.dart';
import '../../../health/data/health_record_storage.dart';
import '../../../health/data/metrics_summary.dart';
import '../../../health/presentation/pages/add_health_record_screen.dart';
import '../../../health/presentation/pages/health_metrics_screen.dart';
import '../../../profile/data/profile_storage.dart';
import '../../../profile/presentation/pages/profile_list_screen.dart';
import 'package:ui_healthapp/features/home/presentation/widgets/heart_rate_card.dart';

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  late final HealthRecordStorage _storage;
  late final HealthInsightsService _insightsService;
  late final GetCachedUserUseCase _getCachedUserUseCase;
  late final ProfileStorage _profileStorage;
  List<HealthRecord> _records = [];
  List<HealthRecord> _recentRecords = [];
  List<HealthAlert> _serverAlerts = [];
  MetricsAggregateSummary? _metricsSummary;
  String _greetingName = 'Gia đình';
  bool _isLoadingRecords = true;
  bool _isLoadingInsights = false;
  int? _currentUserId; // Added for HeartRateCard

  @override
  void initState() {
    super.initState();
    _storage = HealthRecordStorage();
    _storage.addListener(_handleStorageChanged);
    _profileStorage = ProfileStorage();
    _profileStorage.addListener(_handleProfileChanged);
    _insightsService = HealthInsightsService();
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _loadInitialData();
  }

  @override
  void dispose() {
    _storage.removeListener(_handleStorageChanged);
    _profileStorage.removeListener(_handleProfileChanged);
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final user = await _getCachedUserUseCase();
      if (user != null) {
        await _storage.initialize(userId: user.id);
        await _profileStorage.initialize(userId: user.id);
        _currentUserId = user.id; // Set current user ID
      }
      if (!mounted) return;
      setState(() {
        _greetingName = user?.fullName?.isNotEmpty == true
            ? user!.fullName!
            : user?.email ?? 'Gia đình';
        _records = _storage.getAllRecords();
        _isLoadingRecords = false;
      });
      if (user != null) {
        await _loadInsights(user.id);
      }
    } on ApiException catch (error) {
      _showMessage(error.message, true);
      if (mounted) {
        setState(() => _isLoadingRecords = false);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Không thể tải dữ liệu sức khỏe.', true);
        setState(() => _isLoadingRecords = false);
      }
    }
  }

  void _handleStorageChanged() {
    if (!mounted) return;
    setState(() {
      _records = _storage.getAllRecords();
      _isLoadingRecords = false;
    });
  }

  void _handleProfileChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadInsights(int userId) async {
    setState(() => _isLoadingInsights = true);
    try {
      final recentFuture = _insightsService.fetchRecentMetrics(
        userId: userId,
        limit: 6,
      );
      final summaryFuture = _insightsService.fetchAggregates(userId: userId);
      final alertsFuture = _insightsService.fetchServerAlerts(
        userId: userId,
        limit: 6,
      );

      final recent = await recentFuture;
      final summary = await summaryFuture;
      final alerts = await alertsFuture;

      if (!mounted) return;
      setState(() {
        _recentRecords = recent;
        _metricsSummary = summary;
        _serverAlerts = alerts;
        _isLoadingInsights = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, true);
      setState(() => _isLoadingInsights = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingInsights = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileCount =
        _metricsSummary?.profilesTracked ?? _profileStorage.count;
    final totalRecords = _metricsSummary?.totalRecords ?? _records.length;
    final lastUpdatedLabel = _formatSummaryTime(
      _metricsSummary?.latestRecordedAt,
    );
    final recentActivityRecords = _recentRecords.isNotEmpty
        ? _recentRecords
        : _records;
    final isRecentLoading =
        (recentActivityRecords.isEmpty && _isLoadingRecords) ||
        (_recentRecords.isEmpty && _isLoadingInsights);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4A90E2), Color(0xFF357ABD)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Xin chào 👋',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              _greetingName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.notifications_outlined,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                _showNotificationsDropdown(context);
                              },
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.settings_outlined,
                                color: Colors.white,
                              ),
                              onPressed: () => _showLogoutDialog(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          HealthStatItem(
                            icon: Icons.family_restroom,
                            value: profileCount.toString(),
                            label: 'Thành viên',
                          ),
                          HealthStatItem(
                            icon: Icons.favorite,
                            value: totalRecords.toString(),
                            label: 'Bản ghi',
                          ),
                          HealthStatItem(
                            icon: Icons.update,
                            value: lastUpdatedLabel,
                            label: 'Lần cập nhật',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Chức năng chính',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C3E50),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FeatureCard(
                            icon: Icons.person_add,
                            title: 'Hồ sơ\ncá nhân',
                            subtitle: 'Quản lý thông tin',
                            color: const Color(0xFF6C63FF),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const ProfileListScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: FeatureCard(
                            icon: Icons.monitor_heart,
                            title: 'Chỉ số\nsức khỏe',
                            subtitle: 'BMI, BP, HR',
                            color: const Color(0xFFFF6B9D),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const HealthMetricsScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FeatureCard(
                            icon: Icons.show_chart,
                            title: 'Biểu đồ\ntheo dõi',
                            subtitle: 'Xem xu hướng',
                            color: const Color(0xFF4ECDC4),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ChartsScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: FeatureCard(
                            icon: Icons.warning_amber_rounded,
                            title: 'Cảnh báo\nvượt mức',
                            subtitle: 'Thông báo ngay',
                            color: const Color(0xFFFFB74D),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AlertsScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_currentUserId != null) ...[
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: HeartRateCard(userId: _currentUserId!),
                ),
              ],
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Hoạt động gần đây',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C3E50),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: RecentActivityList(
                  records: recentActivityRecords,
                  isLoading: isRecentLoading,
                ),
              ),
              const SizedBox(height: 24),
              if (_serverAlerts.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Cảnh báo mới nhất',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2C3E50),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: _serverAlerts.take(3).map((alert) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AlertCard(alert: alert),
                      );
                    }).toList(),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AlertsScreen(),
                      ),
                    );
                  },
                  child: const Text('Xem tất cả cảnh báo'),
                ),
              ],
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showQuickAddDialog(context);
        },
        backgroundColor: const Color(0xFF4A90E2),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có muốn đăng xuất khỏi ứng dụng?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _handleLogout(context);
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final navigator = Navigator.of(context);
    final signOutUseCase = SignOutUseCase(AuthDependencies.buildRepository());

    await signOutUseCase();
    HealthRecordStorage().clear();

    if (!navigator.mounted) return;

    navigator.pushNamedAndRemoveUntil(AppRoutes.onboarding, (route) => false);
  }

  void _showQuickAddDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => QuickAddSheet(
        onRecordSelected: (type) {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddHealthRecordScreen(type: type),
            ),
          );
        },
      ),
    );
  }

  void _showNotificationsDropdown(BuildContext context) {
    List<HealthRecord> healthRecords = List<HealthRecord>.from(_records);
    healthRecords.sort((a, b) => b.recordDate.compareTo(a.recordDate));

    List<ProfileData> profiles = _profileStorage.getAllProfiles();

    List<NotificationItem> notifications = [];

    final alerts = _serverAlerts.isNotEmpty
        ? _serverAlerts
        : AlertGenerator.generateAlertsFromRecords(healthRecords);
    for (var alert in alerts.take(3)) {
      notifications.add(
        NotificationItem(
          icon: Icons.warning_amber,
          iconColor: alert.level == AlertLevel.danger
              ? Colors.red
              : Colors.orange,
          title: alert.message,
          subtitle: alert.profileName,
          time: _getTimeAgo(alert.timestamp),
          type: 'alert',
        ),
      );
    }

    for (var profile in profiles.take(2)) {
      notifications.add(
        NotificationItem(
          icon: Icons.person,
          iconColor: Colors.blue,
          title: 'Hồ sơ cập nhật',
          subtitle: profile.name,
          time: '3 giờ trước',
          type: 'profile',
        ),
      );
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.notifications, color: Color(0xFF4A90E2)),
            const SizedBox(width: 8),
            const Text('Thông báo mới'),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: notification.iconColor.withOpacity(0.1),
                  child: Icon(notification.icon, color: notification.iconColor),
                ),
                title: Text(
                  notification.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(notification.subtitle),
                    Text(
                      notification.time,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _formatSummaryTime(DateTime? timestamp) {
    if (timestamp == null) return '--';
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    }
    return '${timestamp.day}/${timestamp.month}';
  }

  String _getTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays == 1) {
      return 'Hôm qua';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${(difference.inDays / 7).floor()} tuần trước';
    }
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

class QuickAddSheet extends StatelessWidget {
  const QuickAddSheet({super.key, required this.onRecordSelected});

  final ValueChanged<HealthRecordType> onRecordSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ghi nhận nhanh',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          _QuickAddTile(
            color: const Color(0xFF4A90E2),
            icon: Icons.scale,
            title: 'Ghi BMI',
            subtitle: 'Chiều cao & cân nặng',
            onTap: () => onRecordSelected(HealthRecordType.bmi),
          ),
          _QuickAddTile(
            color: const Color(0xFFFF6B9D),
            icon: Icons.favorite,
            title: 'Ghi huyết áp',
            subtitle: 'Tâm thu & tâm trương',
            onTap: () => onRecordSelected(HealthRecordType.bloodPressure),
          ),
          _QuickAddTile(
            color: const Color(0xFF4ECDC4),
            icon: Icons.monitor_heart,
            title: 'Ghi nhịp tim',
            subtitle: 'Nhịp tim/phút',
            onTap: () => onRecordSelected(HealthRecordType.heartRate),
          ),
        ],
      ),
    );
  }
}

class RecentActivityList extends StatelessWidget {
  const RecentActivityList({
    super.key,
    required this.records,
    required this.isLoading,
  });

  final List<HealthRecord> records;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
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
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final sorted = List<HealthRecord>.from(records)
      ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
    final recentRecords = sorted.take(3).toList();

    if (recentRecords.isEmpty) {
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
              Icon(Icons.history, size: 48, color: Colors.grey[300]),
              const SizedBox(height: 12),
              Text(
                'Chưa có hoạt động nào',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: recentRecords.map((record) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ActivityItem(
            icon: _getActivityIcon(record.type),
            title: _getActivityTitle(record.type),
            subtitle: '${record.profileName} - ${record.displayValue}',
            time: _timeAgo(record.recordDate),
            color: _getActivityColor(record.type),
          ),
        );
      }).toList(),
    );
  }

  IconData _getActivityIcon(HealthRecordType type) {
    switch (type) {
      case HealthRecordType.bmi:
        return Icons.add_circle;
      case HealthRecordType.bloodPressure:
        return Icons.favorite;
      case HealthRecordType.heartRate:
        return Icons.monitor_heart;
    }
  }

  String _getActivityTitle(HealthRecordType type) {
    switch (type) {
      case HealthRecordType.bmi:
        return 'Đã thêm chỉ số BMI';
      case HealthRecordType.bloodPressure:
        return 'Đã ghi nhận huyết áp';
      case HealthRecordType.heartRate:
        return 'Đã ghi nhận nhịp tim';
    }
  }

  Color _getActivityColor(HealthRecordType type) {
    switch (type) {
      case HealthRecordType.bmi:
        return Colors.green;
      case HealthRecordType.bloodPressure:
        return Colors.red;
      case HealthRecordType.heartRate:
        return Colors.blue;
    }
  }

  String _timeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays == 1) {
      return 'Hôm qua';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else {
      return '${(difference.inDays / 7).floor()} tuần trước';
    }
  }
}

class HealthStatItem extends StatelessWidget {
  const HealthStatItem({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.isWide = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool isWide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: isWide ? 110 : 170,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: isWide
              ? Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2C3E50),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 28),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class ActivityItem extends StatelessWidget {
  const ActivityItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final Color color;

  @override
  Widget build(BuildContext context) {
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Text(time, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
        ],
      ),
    );
  }
}

class NotificationItem {
  NotificationItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.type,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String time;
  final String type;
}

class _QuickAddTile extends StatelessWidget {
  const _QuickAddTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color,
        child: Icon(icon, color: Colors.white),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
