import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  @override
  Future<UserEntity> signIn({
    required String email,
    required String password,
  }) async {
    final user = await remoteDataSource.signIn(
      email: email,
      password: password,
    );
    await localDataSource.cacheUser(user);
    return user;
  }

  @override
  Future<UserEntity> signUp({
    String? fullName,
    required String email,
    required String password,
  }) async {
    final user = await remoteDataSource.signUp(
      fullName: fullName,
      email: email,
      password: password,
    );
    return user;
  }

  @override
  Future<UserEntity?> getCachedUser() {
    return localDataSource.getCachedUser();
  }

  @override
  Future<void> clearSession() {
    return localDataSource.clearUser();
  }
}
