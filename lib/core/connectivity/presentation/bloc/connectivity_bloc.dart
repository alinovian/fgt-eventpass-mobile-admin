import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../services/connectivity_service.dart';
import 'connectivity_event.dart';
import 'connectivity_state.dart';

/// BLoC for managing network connectivity state
/// Monitors and emits connectivity changes throughout the app
class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
  final ConnectivityService connectivityService;
  StreamSubscription? _connectivitySubscription;

  ConnectivityBloc({required this.connectivityService})
    : super(const ConnectivityInitial()) {
    on<ConnectivityStarted>(_onConnectivityStarted);
    on<ConnectivityChanged>(_onConnectivityChanged);
  }

  /// Handles initial connectivity check and starts listening for changes
  Future<void> _onConnectivityStarted(
    ConnectivityStarted event,
    Emitter<ConnectivityState> emit,
  ) async {
    // Check initial connectivity
    final isConnected = await connectivityService.isConnected();
    emit(
      isConnected ? const ConnectivityOnline() : const ConnectivityOffline(),
    );

    // Listen to connectivity changes
    _connectivitySubscription = connectivityService.onConnectivityChanged
        .listen((isConnected) {
          add(ConnectivityChanged(isConnected));
        });
  }

  /// Handles connectivity changes and emits appropriate state
  void _onConnectivityChanged(
    ConnectivityChanged event,
    Emitter<ConnectivityState> emit,
  ) {
    emit(
      event.isConnected
          ? const ConnectivityOnline()
          : const ConnectivityOffline(),
    );
  }

  @override
  Future<void> close() {
    _connectivitySubscription?.cancel();
    return super.close();
  }
}
