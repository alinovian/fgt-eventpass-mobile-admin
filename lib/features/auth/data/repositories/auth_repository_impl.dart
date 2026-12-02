import 'package:dartz/dartz.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_source/auth_local_data_source.dart';
import '../data_source/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<String, User>> login(String email, String password) async {
    try {
      final userModel = await remoteDataSource.login(email, password);
      if (userModel.token != null) {
        await localDataSource.cacheToken(userModel.token!);
        await localDataSource.cacheUser(userModel);
      }
      return Right(userModel);
    } catch (e) {
      // Bersihkan pesan error agar user friendly
      final msg = e.toString();
      if (msg.contains('Exception:')) {
        final clean = msg.split('Exception:').last.trim();
        return Left(clean);
      }
      if (msg.contains('Network Error:')) {
        final clean = msg.split('Network Error:').last.trim();
        return Left(clean);
      }
      return Left(msg);
    }
  }

  // ... implementasi register dan lainnya sama ...
  @override
  Future<Either<String, User>> register(
    String fullName,
    String email,
    String password,
  ) async {
    try {
      final userModel = await remoteDataSource.register(
        fullName,
        email,
        password,
      );
      return Right(userModel);
    } catch (e) {
      // Bersihkan pesan error agar user friendly
      final msg = e.toString();
      if (msg.contains('Exception:')) {
        final clean = msg.split('Exception:').last.trim();
        return Left(clean);
      }
      if (msg.contains('Network Error:')) {
        final clean = msg.split('Network Error:').last.trim();
        return Left(clean);
      }
      return Left(msg);
    }
  }

  @override
  Future<bool> checkAuthStatus() async {
    final token = await localDataSource.getToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<User?> getCachedUser() async {
    return await localDataSource.getCachedUser();
  }

  @override
  Future<void> logout() async {
    await localDataSource.clearToken();
  }
}
