import 'package:equatable/equatable.dart';

/// Base class for all sync states
abstract class SyncState extends Equatable {
  const SyncState();
  @override
  List<Object?> get props => [];
}

/// Initial state before any sync operation
class SyncInitial extends SyncState {}

/// State when sync is actively in progress
class SyncInProgress extends SyncState {}

/// State when sync completed successfully
class SyncSuccess extends SyncState {}

/// State when sync failed with error message
class SyncFailure extends SyncState {
  final String message;
  const SyncFailure(this.message);
  @override
  List<Object?> get props => [message];
}
