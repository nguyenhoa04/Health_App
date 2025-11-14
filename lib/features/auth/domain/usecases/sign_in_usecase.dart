import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class SignInParams {
  const SignInParams({required this.email, required this.password});

  final String email;
  final String password;
}

class SignInUseCase {
  const SignInUseCase(this._repository);

  final AuthRepository _repository;

  Future<UserEntity> call(SignInParams params) {
    return _repository.signIn(email: params.email, password: params.password);
  }
}
