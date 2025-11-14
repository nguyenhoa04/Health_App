import 'dart:io';

import 'package:flutter/material.dart';

import '../../../profile/data/profile_storage.dart';

class HealthProfileSelector extends StatelessWidget {
  const HealthProfileSelector({
    super.key,
    required this.profiles,
    required this.selectedProfile,
    required this.onChanged,
  });

  final List<ProfileData> profiles;
  final ProfileData? selectedProfile;
  final ValueChanged<ProfileData?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ProfileData>(
          value: selectedProfile,
          hint: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Chọn thành viên'),
          ),
          isExpanded: true,
          icon: const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.arrow_drop_down),
          ),
          itemHeight: 64,
          items: profiles.map((profile) {
            return DropdownMenuItem<ProfileData>(
              value: profile,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF4A90E2).withOpacity(0.1),
                      backgroundImage: profile.avatar != null
                          ? FileImage(profile.avatar!)
                          : null,
                      child: profile.avatar == null
                          ? const Icon(
                              Icons.person,
                              color: Color(0xFF4A90E2),
                              size: 20,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${profile.role} • ${profile.age} tuổi',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class BmiFields extends StatelessWidget {
  const BmiFields({
    super.key,
    required this.heightController,
    required this.weightController,
    required this.onChanged,
    required this.calculatedBmi,
    required this.statusBuilder,
  });

  final TextEditingController heightController;
  final TextEditingController weightController;
  final VoidCallback onChanged;
  final double? calculatedBmi;
  final String Function(double) statusBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _HealthTextField(
                controller: heightController,
                label: 'Chiều cao (cm)',
                hint: '170',
                icon: Icons.height,
                keyboardType: TextInputType.number,
                onChanged: (_) => onChanged(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập chiều cao';
                  }
                  final height = double.tryParse(value);
                  if (height == null || height < 50 || height > 250) {
                    return 'Chiều cao không hợp lệ';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HealthTextField(
                controller: weightController,
                label: 'Cân nặng (kg)',
                hint: '65',
                icon: Icons.monitor_weight_outlined,
                keyboardType: TextInputType.number,
                onChanged: (_) => onChanged(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập cân nặng';
                  }
                  final weight = double.tryParse(value);
                  if (weight == null || weight < 10 || weight > 300) {
                    return 'Cân nặng không hợp lệ';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        if (calculatedBmi != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4A90E2), Color(0xFF357ABD)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'BMI của bạn',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      calculatedBmi!.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      statusBuilder(calculatedBmi!),
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class BloodPressureFields extends StatelessWidget {
  const BloodPressureFields({
    super.key,
    required this.systolicController,
    required this.diastolicController,
  });

  final TextEditingController systolicController;
  final TextEditingController diastolicController;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _HealthTextField(
            controller: systolicController,
            label: 'Tâm thu',
            hint: '120',
            icon: Icons.arrow_upward,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng nhập';
              }
              final systolic = int.tryParse(value);
              if (systolic == null || systolic < 50 || systolic > 250) {
                return 'Không hợp lệ';
              }
              return null;
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 20),
          child: Text(
            '/',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: _HealthTextField(
            controller: diastolicController,
            label: 'Tâm trương',
            hint: '80',
            icon: Icons.arrow_downward,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng nhập';
              }
              final diastolic = int.tryParse(value);
              if (diastolic == null || diastolic < 30 || diastolic > 150) {
                return 'Không hợp lệ';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }
}

class HeartRateField extends StatelessWidget {
  const HeartRateField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _HealthTextField(
      controller: controller,
      label: 'Nhịp tim (bpm)',
      hint: '75',
      icon: Icons.monitor_heart,
      keyboardType: TextInputType.number,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Vui lòng nhập nhịp tim';
        }
        final heartRate = int.tryParse(value);
        if (heartRate == null || heartRate < 30 || heartRate > 250) {
          return 'Nhịp tim không hợp lệ (30-250 bpm)';
        }
        return null;
      },
    );
  }
}

class NotesField extends StatelessWidget {
  const NotesField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: 'Nhập ghi chú (nếu có)...',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }
}

class _HealthTextField extends StatelessWidget {
  const _HealthTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.keyboardType,
    this.onChanged,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      onChanged: onChanged,
      validator: validator,
    );
  }
}
