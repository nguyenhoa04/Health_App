import 'package:flutter/material.dart';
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
  
  void _refreshData() {
    setState(() {});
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
            icon: const Icon(Icons.search),  // ← THÊM NÚT TÌM KIẾM
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SearchScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: profiles.isEmpty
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
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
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
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddProfileScreen(),
            ),
          );
          
          if (result == true) {
            _refreshData();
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
            onPressed: () {
              ProfileStorage().deleteProfile(profile.id);
              Navigator.pop(context);
              _refreshData();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Đã xóa hồ sơ'),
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
