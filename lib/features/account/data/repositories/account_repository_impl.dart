import 'package:dartz/dartz.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../data_source/account_remote_data_source.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AccountRemoteDataSource remoteDataSource;

  AccountRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Exception, Account>> getUserProfile() async {
    try {
      final account = await remoteDataSource.getUserProfile();
      return Right(account);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, bool>> updateProfile(
    String name,
    String email,
  ) async {
    try {
      final result = await remoteDataSource.updateProfile(name, email);
      return Right(result);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, bool>> changePassword(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    try {
      final result = await remoteDataSource.changePassword(
        oldPassword,
        newPassword,
        confirmPassword,
      );
      return Right(result);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }
}
