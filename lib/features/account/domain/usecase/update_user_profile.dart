import 'package:dartz/dartz.dart';
import '../repositories/account_repository.dart';

class UpdateUserProfile {
  final AccountRepository repository;

  UpdateUserProfile({required this.repository});

  Future<Either<Exception, bool>> call(String name, String email) async {
    return await repository.updateProfile(name, email);
  }
}
