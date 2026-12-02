import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../features/event/domain/repositories/event_repository.dart';
import '../../../../features/guest/domain/repositories/guest_repository.dart';
import '../../../../features/checkin/domain/repositories/checkin_repository.dart';
import '../../../services/connectivity_service.dart';
import 'sync_event.dart';
import 'sync_state.dart';
import 'dart:async';

/// BLoC for managing background data synchronization
/// Handles auto-sync when device comes back online
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final EventRepository eventRepository;
  final GuestRepository guestRepository;
  final CheckinRepository checkinRepository;
  final ConnectivityService connectivityService;

  StreamSubscription<bool>? _connectivitySubscription;
  bool _wasOffline = false;

  /// Initialize sync bloc with repositories and connectivity service
  SyncBloc({
    required this.eventRepository,
    required this.guestRepository,
    required this.checkinRepository,
    required this.connectivityService,
  }) : super(SyncInitial()) {
    // Register event handlers
    on<SyncStarted>(_onSyncStarted);
    on<ConnectivityChanged>(_onConnectivityChanged);

    // Initialize offline state
    _initializeConnectivityState();

    // Listen to connectivity changes
    _connectivitySubscription = connectivityService.onConnectivityChanged
        .listen((isConnected) {
          add(ConnectivityChanged(isConnected));
        });
  }

  /// Initialize connectivity state on bloc startup
  Future<void> _initializeConnectivityState() async {
    _wasOffline = !(await connectivityService.isConnected());
  }

  @override
  Future<void> close() {
    _connectivitySubscription?.cancel();
    return super.close();
  }

  /// Handle connectivity changes and trigger auto-sync when back online
  Future<void> _onConnectivityChanged(
    ConnectivityChanged event,
    Emitter<SyncState> emit,
  ) async {
    // Trigger auto-sync if device was offline and now online
    if (_wasOffline && event.isConnected) {
      add(SyncStarted());
    }

    // Update offline state
    _wasOffline = !event.isConnected;
  }

  /// Execute full data synchronization across all repositories
  /// Syncs: offline check-ins (push), events, guests, tickets (pull)
  Future<void> _onSyncStarted(
    SyncStarted event,
    Emitter<SyncState> emit,
  ) async {
    emit(SyncInProgress());

    // Collect errors but attempt to complete all sync operations
    List<String> errors = [];

    // ========================================================================
    // 1. Sync Offline Check-ins (Priority: Push to Server)
    // ========================================================================
    try {
      await checkinRepository.syncOfflineCheckins();
    } catch (e) {
      errors.add("Offline check-in sync error: $e");
    }

    // ========================================================================
    // 2. Fetch Events from Server (Pull)
    // ========================================================================
    try {
      final result = await eventRepository.getEvents();
      result.fold(
        (l) => errors.add("Events sync error: ${l.toString()}"),
        (r) {},
      );
    } catch (e) {
      errors.add("Events fetch error: $e");
    }

    // ========================================================================
    // 3. Fetch Guests from Server (Pull)
    // ========================================================================
    try {
      final result = await guestRepository.getAllGuests();
      result.fold(
        (l) => errors.add("Guests sync error: ${l.toString()}"),
        (r) {},
      );
    } catch (e) {
      errors.add("Guests fetch error: $e");
    }

    // ========================================================================
    // 4. Fetch Tickets/Participants for All Events (Pull)
    // ========================================================================
    // Populate tickets table locally for offline check-in validation
    try {
      await eventRepository.getEvents();

      final eventsEither = await eventRepository
          .getEvents(); // usage of cached is fine, but we want fresh.

      if (eventsEither.isRight()) {
        final events = eventsEither.getOrElse(() => []);
        for (var event in events) {
          try {
            // Sync participants to ensure qrcode, status, AND FACE EMBEDDINGS are cached
            // CheckinRepository.searchParticipants uses scanner endpoint which returns full data including faceEmbedding
            // and caches it to both tickets and guests tables.
            final participants = await checkinRepository.searchParticipants(
              event.id,
            );
            print(
              "Successfully synced ${participants.length} participants for event ${event.id}",
            );
          } catch (e) {
            // Continue with other events if one fails
          }
        }
      }
    } catch (e) {
      errors.add("Tickets sync error: $e");
    }

    // ========================================================================
    // Final: Emit Result State
    // ========================================================================
    // If any sync operation failed, emit failure state
    if (errors.isNotEmpty) {
      // Log all errors to console
      for (var e in errors) {
        print("Sync Error: $e");
      }
      emit(SyncFailure(errors.join("\n")));
    } else {
      emit(SyncSuccess());
    }
  }
}
