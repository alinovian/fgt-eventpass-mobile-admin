import 'package:equatable/equatable.dart';

/// Base class for all connectivity events
abstract class ConnectivityEvent extends Equatable {
  const ConnectivityEvent();

  @override
  List<Object?> get props => [];
}

/// Event to start monitoring connectivity
class ConnectivityStarted extends ConnectivityEvent {}

/// Event triggered when connectivity status changes
class ConnectivityChanged extends ConnectivityEvent {
  final bool isConnected;

  const ConnectivityChanged(this.isConnected);

  @override
  List<Object?> get props => [isConnected];
}
