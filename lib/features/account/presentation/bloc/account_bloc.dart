import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/get_user_profile.dart';
import '../../domain/usecase/update_user_profile.dart';
import '../../domain/usecase/change_password.dart';
import 'account_event.dart';
import 'account_state.dart';

class AccountBloc extends Bloc<AccountEvent, AccountState> {
  final GetUserProfile getUserProfile;
  final UpdateUserProfile updateUserProfile;
  final ChangePassword changePassword;

  AccountBloc({
    required this.getUserProfile,
    required this.updateUserProfile,
    required this.changePassword,
  }) : super(AccountInitial()) {
    on<LoadUserProfile>(_onLoadUserProfile);
    on<UpdateProfileRequested>(_onUpdateUserProfile);
    on<ChangePasswordRequested>(_onChangePassword);
    on<ClearAccount>(_onClearAccount);
  }

  Future<void> _onLoadUserProfile(
    LoadUserProfile event,
    Emitter<AccountState> emit,
  ) async {
    emit(AccountLoading());

    final result = await getUserProfile();
    result.fold((exception) {
      if (exception.toString().contains('Authentication failed')) {
        emit(
          const AccountError(message: 'Session expired. Please login again.'),
        );
      } else {
        emit(AccountError(message: exception.toString()));
      }
    }, (account) => emit(AccountLoaded(account: account)));
  }

  Future<void> _onUpdateUserProfile(
    UpdateProfileRequested event,
    Emitter<AccountState> emit,
  ) async {
    emit(AccountUpdating());

    final result = await updateUserProfile(event.name, event.email);
    result.fold(
      (exception) {
        emit(
          AccountError(
            message: exception.toString().replaceAll('Exception: ', ''),
          ),
        );
      },
      (success) {
        emit(const AccountUpdated(message: 'Profil berhasil diperbarui'));
      },
    );
  }

  Future<void> _onChangePassword(
    ChangePasswordRequested event,
    Emitter<AccountState> emit,
  ) async {
    emit(PasswordChanging());

    final result = await changePassword(
      event.oldPassword,
      event.newPassword,
      event.confirmPassword,
    );

    result.fold(
      (exception) {
        emit(
          AccountError(
            message: exception.toString().replaceAll('Exception: ', ''),
          ),
        );
      },
      (success) {
        emit(const PasswordChanged(message: 'Password berhasil diganti'));
      },
    );
  }

  void _onClearAccount(ClearAccount event, Emitter<AccountState> emit) {
    emit(AccountInitial());
  }
}
