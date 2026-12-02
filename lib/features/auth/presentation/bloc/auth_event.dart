import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  @override
  List<Object> get props => [];
}

// Event saat aplikasi baru dibuka (cek token)
class AppStarted extends AuthEvent {}

// Event saat tombol login ditekan
class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  LoginRequested(this.email, this.password);

  @override
  List<Object> get props => [email, password];
}

// Event saat tombol register ditekan
class RegisterRequested extends AuthEvent {
  final String fullName;
  final String email;
  final String password;

  RegisterRequested(this.fullName, this.email, this.password);

  @override
  List<Object> get props => [fullName, email, password];
}

// Event saat tombol logout ditekan
class LogoutRequested extends AuthEvent {}

// Event saat update user data (name, email)
class UpdateUserDataRequested extends AuthEvent {
  final String name;
  final String email;

  UpdateUserDataRequested({required this.name, required this.email});

  @override
  List<Object> get props => [name, email];
}
