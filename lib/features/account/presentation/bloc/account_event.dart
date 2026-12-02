import 'package:equatable/equatable.dart';

abstract class AccountEvent extends Equatable {
  const AccountEvent();

  @override
  List<Object> get props => [];
}

class LoadUserProfile extends AccountEvent {}

class UpdateProfileRequested extends AccountEvent {
  final String name;
  final String email;

  const UpdateProfileRequested({required this.name, required this.email});

  @override
  List<Object> get props => [name, email];
}

class ChangePasswordRequested extends AccountEvent {
  final String oldPassword;
  final String newPassword;
  final String confirmPassword;

  const ChangePasswordRequested({
    required this.oldPassword,
    required this.newPassword,
    required this.confirmPassword,
  });

  @override
  List<Object> get props => [oldPassword, newPassword, confirmPassword];
}

class UpdateAuthUserRequested extends AccountEvent {
  final String name;
  final String email;

  const UpdateAuthUserRequested({required this.name, required this.email});

  @override
  List<Object> get props => [name, email];
}

class ClearAccount extends AccountEvent {}
