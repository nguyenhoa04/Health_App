class UserEntity {
  const UserEntity({
    required this.id,
    required this.email,
    this.fullName,
    required this.createdAt,
  });

  final int id;
  final String email;
  final String? fullName;
  final DateTime createdAt;
}
