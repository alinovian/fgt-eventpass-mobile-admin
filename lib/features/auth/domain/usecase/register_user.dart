import 'package:dartz/dartz.dart';
import '../repositories/auth_repository.dart';
import '../entities/user.dart';

class RegisterUser {
  final AuthRepository repository;

  RegisterUser(this.repository);

  Future<Either<String, User>> call(
    String fullName,
    String email,
    String password,
  ) async {
    return await repository.register(fullName, email, password);
  }
}
