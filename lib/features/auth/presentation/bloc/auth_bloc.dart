import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'auth_event.dart';
import 'auth_state.dart';
import '../../domain/entities/user.dart';

// Import UseCases yang baru dibuat
import '../../domain/usecase/login_user.dart';
import '../../domain/usecase/register_user.dart';
import '../../domain/usecase/check_auth_status.dart';
import '../../domain/usecase/get_cached_user.dart';
import '../../domain/usecase/logout_user.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  // Inject UseCases, BUKAN Repository
  final LoginUser loginUser;
  final RegisterUser registerUser;
  final CheckAuthStatus checkAuthStatus;
  final GetCachedUser getCachedUser;
  final LogoutUser logoutUser;

  // Store last failed request for retry
  String? _lastFailedEmail;
  String? _lastFailedPassword;
  bool _isRetrying = false;

  AuthBloc({
    required this.loginUser,
    required this.registerUser,
    required this.checkAuthStatus,
    required this.getCachedUser,
    required this.logoutUser,
  }) : super(AuthInitial()) {
    // Listen to connectivity changes
    Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final hasConnection = results.any(
        (result) => result != ConnectivityResult.none,
      );
      if (hasConnection && _lastFailedEmail != null && !_isRetrying) {
        // Auto retry login when connection is restored
        add(LoginRequested(_lastFailedEmail!, _lastFailedPassword!));
      }
    });
    on<AppStarted>((event, emit) async {
      final isLoggedIn = await checkAuthStatus.call();
      if (isLoggedIn) {
        final cachedUser = await getCachedUser.call();
        if (cachedUser != null) {
          emit(AuthAuthenticated(user: cachedUser));
        } else {
          // Fallback to dummy data if cache is empty
          const user = User(
            id: '1',
            email: 'admin@eventpass.com',
            fullName: 'Admin EventPass',
          );
          emit(AuthAuthenticated(user: user));
        }
      } else {
        emit(AuthUnauthenticated());
      }
    });

    on<LoginRequested>((event, emit) async {
      emit(AuthLoading());
      _isRetrying = true;

      final result = await loginUser.call(
        event.email,
        event.password,
      ); // Panggil UseCase

      result.fold(
        (error) {
          // Store credentials for potential retry
          _lastFailedEmail = event.email;
          _lastFailedPassword = event.password;
          _isRetrying = false;
          final errMsg = (error.isEmpty)
              ? 'Login gagal, silakan coba lagi.'
              : error;
          emit(AuthFailure(errMsg));
        },
        (user) {
          // Clear failed credentials on success
          _lastFailedEmail = null;
          _lastFailedPassword = null;
          _isRetrying = false;
          emit(AuthAuthenticated(user: user));
        },
      );
    });

    on<RegisterRequested>((event, emit) async {
      emit(AuthLoading());
      _isRetrying = true;

      final result = await registerUser.call(
        event.fullName,
        event.email,
        event.password,
      );

      result.fold(
        (error) {
          _isRetrying = false;
          emit(AuthFailure(error));
        },
        (user) {
          _isRetrying = false;
          emit(AuthUnauthenticated()); // Sukses regis -> suruh login
        },
      );
    });

    on<LogoutRequested>((event, emit) async {
      // Clear retry data on logout
      _lastFailedEmail = null;
      _lastFailedPassword = null;
      _isRetrying = false;

      await logoutUser.call();
      emit(AuthUnauthenticated());
    });

    on<UpdateUserDataRequested>((event, emit) async {
      // Update user data in current authenticated state
      if (state is AuthAuthenticated) {
        final currentUser = (state as AuthAuthenticated).user;
        final updatedUser = User(
          id: currentUser.id,
          email: event.email,
          fullName: event.name,
        );
        emit(AuthAuthenticated(user: updatedUser));
      }
    });
  }
}
