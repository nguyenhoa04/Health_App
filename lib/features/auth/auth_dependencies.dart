import 'package:ui_healthapp/core/network/api_client.dart';

import 'data/datasources/auth_local_datasource.dart';
import 'data/datasources/auth_remote_datasource.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';

class AuthDependencies {
  const AuthDependencies._();

  static final ApiClient _apiClient = ApiClient();

  static AuthRepository buildRepository() {
    return AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSourceImpl(_apiClient),
      localDataSource: AuthLocalDataSourceImpl(),
    );
  }
}
