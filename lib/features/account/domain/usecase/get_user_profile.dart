import 'package:dartz/dartz.dart';
import '../repositories/account_repository.dart';
import '../entities/account.dart';

class GetUserProfile {
  final AccountRepository repository;

  GetUserProfile(this.repository);

  Future<Either<Exception, Account>> call() async {
    return await repository.getUserProfile();
  }
}
