import 'package:equatable/equatable.dart';

/// Base class for all sync events
abstract class SyncEvent extends Equatable {
  const SyncEvent();
  @override
  List<Object?> get props => [];
}

/// Event to trigger manual or automatic sync
class SyncStarted extends SyncEvent {}

/// Event triggered when network connectivity changes
class ConnectivityChanged extends SyncEvent {
  final bool isConnected;

  const ConnectivityChanged(this.isConnected);

  @override
  List<Object?> get props => [isConnected];
}
