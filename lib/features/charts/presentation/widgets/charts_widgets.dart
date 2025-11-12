import 'package:flutter/material.dart';

import '../../../profile/data/profile_storage.dart';

class ChartsEmptyState extends StatelessWidget {
  const ChartsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Chưa có thành viên nào',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Vui lòng thêm thành viên và ghi nhận chỉ số',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}

class NoProfileSelectedState extends StatelessWidget {
  const NoProfileSelectedState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_outline, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Chọn thành viên để xem biểu đồ',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}

class ChartsFilterSection extends StatelessWidget {
  const ChartsFilterSection({
    super.key,
    required this.profiles,
    required this.selectedProfile,
    required this.periods,
    required this.selectedPeriod,
    required this.onProfileChanged,
    required this.onPeriodChanged,
  });

  final List<ProfileData> profiles;
  final ProfileData? selectedProfile;
  final List<String> periods;
  final String selectedPeriod;
  final ValueChanged<ProfileData?> onProfileChanged;
  final ValueChanged<String> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chọn thành viên',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3E50),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ProfileData>(
                value: selectedProfile,
                isExpanded: true,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                items: profiles.map((profile) {
                  return DropdownMenuItem<ProfileData>(
                    value: profile,
                    child: Text('${profile.name} (${profile.role})'),
                  );
                }).toList(),
                onChanged: onProfileChanged,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Khoảng thời gian:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2C3E50),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: periods.map((period) {
                    final isSelected = selectedPeriod == period;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(period),
                        selected: isSelected,
                        onSelected: (_) => onPeriodChanged(period),
                        selectedColor: const Color(0xFF4A90E2),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey[700],
                          fontSize: 13,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
