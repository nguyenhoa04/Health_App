import 'package:ui_healthapp/core/network/api_client.dart';
import 'package:ui_healthapp/core/network/api_endpoints.dart';

import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> signIn({required String email, required String password});

  Future<UserModel> signUp({
    String? fullName,
    required String email,
    required String password,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final response =
        await _apiClient.post(
              ApiEndpoints.login,
              data: {'email': email, 'password': password},
            );

    return UserModel.fromJson(response);
  }

  @override
  Future<UserModel> signUp({
    String? fullName,
    required String email,
    required String password,
  }) async {
    final payload = <String, dynamic>{
      'email': email,
      'password': password,
      if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
    };

    final response =
        await _apiClient.post(ApiEndpoints.users, data: payload)
            as Map<String, dynamic>;

    return UserModel.fromJson(response);
  }
}
