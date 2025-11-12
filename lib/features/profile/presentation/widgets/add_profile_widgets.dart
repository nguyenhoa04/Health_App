import 'dart:io';

import 'package:flutter/material.dart';

class ProfileImagePicker extends StatelessWidget {
  const ProfileImagePicker({
    super.key,
    required this.image,
    required this.onCameraTap,
    required this.onGalleryTap,
  });

  final File? image;
  final VoidCallback onCameraTap;
  final VoidCallback onGalleryTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: const Color(0xFF4A90E2).withOpacity(0.1),
          backgroundImage: image != null ? FileImage(image!) : null,
          child: image == null
              ? const Icon(
                  Icons.camera_alt,
                  size: 40,
                  color: Color(0xFF4A90E2),
                )
              : null,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: onCameraTap,
              icon: const Icon(Icons.photo_camera),
              label: const Text('Camera'),
            ),
            const SizedBox(width: 16),
            TextButton.icon(
              onPressed: onGalleryTap,
              icon: const Icon(Icons.photo_library),
              label: const Text('Thư viện'),
            ),
          ],
        ),
      ],
    );
  }
}

class GenderRoleSelectors extends StatelessWidget {
  const GenderRoleSelectors({
    super.key,
    required this.genderOptions,
    required this.roleOptions,
    required this.selectedGender,
    required this.selectedRole,
    required this.onGenderChanged,
    required this.onRoleChanged,
  });

  final List<String> genderOptions;
  final List<String> roleOptions;
  final String? selectedGender;
  final String? selectedRole;
  final ValueChanged<String?> onGenderChanged;
  final ValueChanged<String?> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            value: selectedGender,
            decoration: _dropdownDecoration('Giới tính'),
            items: genderOptions
                .map((gender) => DropdownMenuItem(
                      value: gender,
                      child: Text(gender),
                    ))
                .toList(),
            onChanged: onGenderChanged,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<String>(
            value: selectedRole,
            decoration: _dropdownDecoration('Vai trò'),
            items: roleOptions
                .map((role) => DropdownMenuItem(
                      value: role,
                      child: Text(role),
                    ))
                .toList(),
            onChanged: onRoleChanged,
          ),
        ),
      ],
    );
  }

  InputDecoration _dropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    );
  }
}
