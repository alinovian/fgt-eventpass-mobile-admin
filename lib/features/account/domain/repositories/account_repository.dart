import 'package:dartz/dartz.dart';
import '../entities/account.dart';

abstract class AccountRepository {
  Future<Either<Exception, Account>> getUserProfile();
  Future<Either<Exception, bool>> updateProfile(String name, String email);
  Future<Either<Exception, bool>> changePassword(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  );
}
