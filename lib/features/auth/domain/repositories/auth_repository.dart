import 'package:dartz/dartz.dart'; // Library untuk return Either (Gagal/Sukses)
import '../entities/user.dart';

abstract class AuthRepository {
  Future<Either<String, User>> login(String email, String password);
  Future<Either<String, User>> register(
    String fullName,
    String email,
    String password,
  );
  Future<bool> checkAuthStatus(); // Cek token di HP
  Future<User?> getCachedUser(); // Get cached user data
  Future<void> logout();
}
