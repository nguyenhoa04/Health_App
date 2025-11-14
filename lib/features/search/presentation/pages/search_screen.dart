import 'package:flutter/material.dart';
import '../../../profile/data/profile_storage.dart';
import '../widgets/search_widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ProfileData> _allProfiles = [];
  List<ProfileData> _filteredProfiles = [];
  String _selectedRole = 'Tất cả';

  final List<String> _roles = [
    'Tất cả',
    'Bố',
    'Mẹ',
    'Con trai',
    'Con gái',
    'Ông',
    'Bà',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfiles();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadProfiles() {
    setState(() {
      _allProfiles = ProfileStorage().getAllProfiles();
      _filteredProfiles = _allProfiles;
    });
  }

  void _onSearchChanged() {
    _performSearch();
  }

  void _performSearch() {
    String query = _searchController.text.toLowerCase().trim();

    setState(() {
      _filteredProfiles = _allProfiles.where((profile) {
        bool matchesSearch =
            query.isEmpty ||
            profile.name.toLowerCase().contains(query) ||
            profile.age.toString().contains(query);

        bool matchesRole =
            _selectedRole == 'Tất cả' || profile.role == _selectedRole;

        return matchesSearch && matchesRole;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4A90E2),
        foregroundColor: Colors.white,
        title: const Text(
          'Tìm kiếm hồ sơ',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SearchInputSection(
              controller: _searchController,
              onClear: () {
                _searchController.clear();
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: RoleFilterSection(
              roles: _roles,
              selectedRole: _selectedRole,
              onRoleSelected: (role) {
                setState(() {
                  _selectedRole = role;
                  _performSearch();
                });
              },
            ),
          ),
          Expanded(
            child: Column(
              children: [
                SearchResultsHeader(count: _filteredProfiles.length),
                Expanded(
                  child: _filteredProfiles.isEmpty
                      ? SearchEmptyState(
                          hasQuery: _searchController.text.isNotEmpty,
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredProfiles.length,
                          itemBuilder: (context, index) {
                            final profile = _filteredProfiles[index];
                            return ProfileResultCard(
                              profile: profile,
                              onTap: () => _showProfileDetail(profile),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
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
      builder: (context) => ProfileDetailSheetContent(
        profile: profile,
        onClose: () => Navigator.pop(context),
      ),
    );
  }
}
