import 'package:equatable/equatable.dart';
import '../../domain/entities/account.dart';

abstract class AccountState extends Equatable {
  const AccountState();

  @override
  List<Object> get props => [];
}

class AccountInitial extends AccountState {}

class AccountLoading extends AccountState {}

class AccountLoaded extends AccountState {
  final Account account;

  const AccountLoaded({required this.account});

  @override
  List<Object> get props => [account];
}

class AccountUpdating extends AccountState {}

class AccountUpdated extends AccountState {
  final String message;

  const AccountUpdated({required this.message});

  @override
  List<Object> get props => [message];
}

class PasswordChanging extends AccountState {}

class PasswordChanged extends AccountState {
  final String message;

  const PasswordChanged({required this.message});

  @override
  List<Object> get props => [message];
}

class AccountError extends AccountState {
  final String message;

  const AccountError({required this.message});

  @override
  List<Object> get props => [message];
}
