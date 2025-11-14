import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> signIn({required String email, required String password});

  Future<UserEntity> signUp({
    String? fullName,
    required String email,
    required String password,
  });

  Future<UserEntity?> getCachedUser();

  Future<void> clearSession();
}
