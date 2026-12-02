import 'package:dartz/dartz.dart';
import '../repositories/account_repository.dart';

class ChangePassword {
  final AccountRepository repository;

  ChangePassword({required this.repository});

  Future<Either<Exception, bool>> call(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    return await repository.changePassword(
      oldPassword,
      newPassword,
      confirmPassword,
    );
  }
}
