import 'package:flutter/material.dart';
import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';
import '../../data/profile_storage.dart';
import 'add_profile_screen.dart';
import '../../../search/presentation/pages/search_screen.dart';
import '../widgets/profile_list_widgets.dart';

class ProfileListScreen extends StatefulWidget {
  const ProfileListScreen({super.key});

  @override
  State<ProfileListScreen> createState() => _ProfileListScreenState();
}

class _ProfileListScreenState extends State<ProfileListScreen> {
  late final GetCachedUserUseCase _getCachedUserUseCase;
  bool _isLoading = true;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    ProfileStorage().addListener(_handleStorageChange);
    _loadProfiles();
  }

  @override
  void dispose() {
    ProfileStorage().removeListener(_handleStorageChange);
    super.dispose();
  }

  void _handleStorageChange() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadProfiles({bool forceRefresh = false}) async {
    try {
      final user = await _getCachedUserUseCase();
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }
      _currentUserId = user.id;
      await ProfileStorage().initialize(
        userId: user.id,
        forceRefresh: forceRefresh,
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể tải danh sách hồ sơ'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshData() async {
    await _loadProfiles(forceRefresh: true);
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
          'Hồ sơ cá nhân',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search), // ← THÊM NÚT TÌM KIẾM
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : profiles.isEmpty
              ? const ProfileEmptyState()
              : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileSummaryCard(memberCount: profiles.length),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Thành viên',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      Text(
                        '${profiles.length} người',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: profiles.length,
                    itemBuilder: (context, index) {
                      return ProfileListCard(
                        profile: profiles[index],
                        onTap: () => _showProfileDetail(profiles[index]),
                      );
                    },
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _currentUserId == null
            ? null
            : () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddProfileScreen(
                      userId: _currentUserId!,
                    ),
                  ),
                );

                if (result == true) {
                  await _refreshData();
                }
              },
        backgroundColor: const Color(0xFF4A90E2),
        icon: const Icon(Icons.person_add),
        label: const Text('Thêm thành viên'),
      ),
    );
  }

  void _showProfileDetail(ProfileData profile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ProfileDetailSheet(
        profile: profile,
        onDelete: () {
          Navigator.pop(context);
          _confirmDelete(profile);
        },
      ),
    );
  }

  void _confirmDelete(ProfileData profile) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa hồ sơ'),
        content: Text('Bạn có chắc muốn xóa hồ sơ của ${profile.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await ProfileStorage().deleteProfile(profile.id);
                if (!mounted) return;
                Navigator.pop(context);
                await _refreshData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã xóa hồ sơ'),
                    backgroundColor: Colors.green,
                  ),
                );
              } on ApiException catch (error) {
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(error.message),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
