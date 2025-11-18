import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/profile_storage.dart';

class ProfileEmptyState extends StatelessWidget {
  const ProfileEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 24),
          Text(
            'Chưa có thành viên nào',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bấm nút bên dưới để thêm thành viên',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}

class ProfileSummaryCard extends StatelessWidget {
  const ProfileSummaryCard({super.key, required this.memberCount});

  final int memberCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A90E2), Color(0xFF357ABD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A90E2).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SummaryItem(
            icon: Icons.family_restroom,
            value: '$memberCount',
            label: 'Thành viên',
          ),
          const _Divider(),
          const _SummaryItem(
            icon: Icons.favorite,
            value: '98%',
            label: 'Sức khỏe',
          ),
          const _Divider(),
          const _SummaryItem(
            icon: Icons.calendar_today,
            value: '15',
            label: 'Ngày theo dõi',
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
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
            fontSize: 20,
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

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 40, width: 1, color: Colors.white30);
  }
}

class ProfileListCard extends StatelessWidget {
  const ProfileListCard({
    super.key,
    required this.profile,
    required this.onTap,
  });

  final ProfileData profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roleColor = _roleColor(profile.role);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Hero(
                  tag: 'profile_${profile.id}',
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: roleColor, width: 3),
                    ),
                    child: CircleAvatar(
                      radius: 35,
                      backgroundColor: roleColor.withOpacity(0.1),
                      backgroundImage: profile.avatar != null
                          ? FileImage(profile.avatar!)
                          : null,
                      child: profile.avatar == null
                          ? Icon(
                              _genderIcon(profile.gender),
                              size: 35,
                              color: roleColor,
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              profile.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2C3E50),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: roleColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              profile.role ?? 'Chưa chọn',
                              style: TextStyle(
                                fontSize: 12,
                                color: roleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.cake, size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            '${profile.age} tuổi',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            _genderIcon(profile.gender),
                            size: 14,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            profile.gender ?? 'Chưa chọn',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      if (profile.bmi != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _HealthTag(
                              text: 'BMI: ${profile.bmi!.toStringAsFixed(1)}',
                              color: Colors.green,
                            ),
                            const SizedBox(width: 8),
                            _HealthTag(
                              text: profile.bmiStatus,
                              color: Colors.blue,
                            ),
                          ],
                        ),
                      ],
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

  static IconData _genderIcon(String? gender) {
    switch (gender) {
      case 'Nam':
        return Icons.male;
      case 'Nữ':
        return Icons.female;
      default:
        return Icons.person;
    }
  }

  static Color _roleColor(String? role) {
    switch (role) {
      case 'Bố':
        return const Color(0xFF4A90E2);
      case 'Mẹ':
        return const Color(0xFFFF6B9D);
      case 'Con trai':
        return const Color(0xFF4ECDC4);
      case 'Con gái':
        return const Color(0xFFFFB74D);
      case 'Ông':
        return const Color(0xFF9C27B0);
      case 'Bà':
        return const Color(0xFF6C63FF);
      default:
        return Colors.grey;
    }
  }
}

class _HealthTag extends StatelessWidget {
  const _HealthTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class ProfileDetailSheet extends StatelessWidget {
  const ProfileDetailSheet({
    super.key,
    required this.profile,
    required this.onDelete,
  });

  final ProfileData profile;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final roleColor = ProfileListCard._roleColor(profile.role);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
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
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: roleColor.withOpacity(0.1),
                  backgroundImage: profile.avatar != null
                      ? FileImage(profile.avatar!)
                      : null,
                  child: profile.avatar == null
                      ? Icon(
                          ProfileListCard._genderIcon(profile.gender),
                          size: 50,
                          color: roleColor,
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  profile.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Center(
                child: Text(
                  '${profile.role ?? 'Chưa chọn'} • ${profile.age} tuổi',
                  style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Thông tin chi tiết',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _DetailRow(label: 'Ngày sinh', value: profile.dateOfBirth ?? 'Chưa chọn'),
              _DetailRow(label: 'Giới tính', value: profile.gender ?? 'Chưa chọn'),
              _DetailRow(label: 'Vị trí', value: profile.role ?? 'Chưa chọn'),
              if (profile.height != null)
                _DetailRow(label: 'Chiều cao', value: '${profile.height} cm'),
              if (profile.weight != null)
                _DetailRow(label: 'Cân nặng', value: '${profile.weight} kg'),
              if (profile.bmi != null)
                _DetailRow(
                  label: 'BMI',
                  value:
                      '${profile.bmi!.toStringAsFixed(1)} (${profile.bmiStatus})',
                ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete, color: Colors.red),
                      label: const Text(
                        'Xóa',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.history),
                      label: const Text('Lịch sử'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4A90E2),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 15, color: Colors.grey[600])),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3E50),
            ),
          ),
        ],
      ),
    );
  }
}
