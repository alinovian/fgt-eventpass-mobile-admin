import 'package:equatable/equatable.dart';
import '../../domain/entities/user.dart';

abstract class AuthState extends Equatable {
  @override
  List<Object?> get props => [];
}

// State awal (sebelum apa-apa terjadi)
class AuthInitial extends AuthState {}

// State saat proses loading (tampilkan spinner)
class AuthLoading extends AuthState {}

// State jika user terdeteksi sudah login (punya token)
class AuthAuthenticated extends AuthState {
  final User user;

  AuthAuthenticated({required this.user});

  @override
  List<Object?> get props => [user];
}

// State jika user belum login / logout
class AuthUnauthenticated extends AuthState {}

// State jika terjadi error (tampilkan snackbar)
class AuthFailure extends AuthState {
  final String message;

  AuthFailure(this.message);

  @override
  List<Object> get props => [message];
}
