import 'package:dartz/dartz.dart';
import '../repositories/auth_repository.dart';
import '../entities/user.dart';

class LoginUser {
  final AuthRepository repository;

  LoginUser(this.repository);

  // 'call' membuat class bisa dipanggil seperti function: loginUser(email, pass)
  Future<Either<String, User>> call(String email, String password) async {
    return await repository.login(email, password);
  }
}
