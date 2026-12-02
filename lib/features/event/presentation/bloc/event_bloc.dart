import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/event.dart';
import '../../domain/usecase/get_events.dart';
import '../../domain/usecase/get_event_by_id.dart';
import '../../domain/usecase/create_event.dart';
import '../../domain/usecase/update_event.dart';
import '../../domain/usecase/delete_event.dart';
import 'event_event.dart';
import 'event_state.dart';

/// BLoC for managing event state and operations
/// Handles CRUD operations and state transitions for events
class EventBloc extends Bloc<EventEvent, EventState> {
  final GetEvents getEvents;
  final GetEventById getEventById;
  final CreateEvent createEvent;
  final UpdateEvent updateEvent;
  final DeleteEvent deleteEvent;

  EventBloc({
    required this.getEvents,
    required this.getEventById,
    required this.createEvent,
    required this.updateEvent,
    required this.deleteEvent,
  }) : super(EventInitial()) {
    on<LoadEvents>(_onLoadEvents);
    on<LoadEventById>(_onLoadEventById);
    on<CreateEventRequested>(_onCreateEventRequested);
    on<UpdateEventRequested>(_onUpdateEventRequested);
    on<DeleteEventRequested>(_onDeleteEventRequested);
    on<RefreshEvents>(_onRefreshEvents);
    on<ClearEvents>(_onClearEvents);
  }

  Future<void> _onLoadEvents(LoadEvents event, Emitter<EventState> emit) async {
    emit(EventLoading());

    final result = await getEvents();
    result.fold((exception) {
      if (exception.toString().contains('Authentication failed')) {
        emit(const EventError(message: 'Session expired. Please login again.'));
      } else {
        emit(EventError(message: exception.toString()));
      }
    }, (events) => emit(EventLoaded(events: events)));
  }

  Future<void> _onLoadEventById(
    LoadEventById event,
    Emitter<EventState> emit,
  ) async {
    emit(EventDetailLoading());

    final result = await getEventById(event.id);
    result.fold(
      (exception) => emit(EventError(message: exception.toString())),
      (eventDetail) => emit(EventDetailLoaded(event: eventDetail)),
    );
  }

  Future<void> _onCreateEventRequested(
    CreateEventRequested event,
    Emitter<EventState> emit,
  ) async {
    // Capture current events to preserve them
    List<Event>? currentEvents;
    if (state is EventLoaded) {
      currentEvents = (state as EventLoaded).events;
    } else if (state is EventError) {
      currentEvents = (state as EventError).events;
    }

    emit(EventCreating(events: currentEvents));

    final result = await createEvent(
      name: event.name,
      description: event.description,
      location: event.location,
      date: event.date,
      time: event.time,
      token: event.token,
      userID: event.userID,
    );

    result.fold(
      (exception) => emit(
        EventError(message: exception.toString(), events: currentEvents),
      ),
      (createdEvent) {
        emit(EventCreated(event: createdEvent));
        // Reload events after creating
        add(LoadEvents());
      },
    );
  }

  Future<void> _onUpdateEventRequested(
    UpdateEventRequested event,
    Emitter<EventState> emit,
  ) async {
    // Capture current events to preserve them
    List<Event>? currentEvents;
    if (state is EventLoaded) {
      currentEvents = (state as EventLoaded).events;
    } else if (state is EventError) {
      currentEvents = (state as EventError).events;
    }

    emit(EventUpdating(events: currentEvents));

    final result = await updateEvent(
      id: event.id,
      name: event.name,
      description: event.description,
      location: event.location,
      date: event.date,
      time: event.time,
      token: event.token,
    );

    result.fold(
      (exception) => emit(
        EventError(message: exception.toString(), events: currentEvents),
      ),
      (_) {
        emit(const EventUpdated());
        // Reload events after updating
        add(LoadEvents());
      },
    );
  }

  Future<void> _onDeleteEventRequested(
    DeleteEventRequested event,
    Emitter<EventState> emit,
  ) async {
    emit(EventDeleting());

    final result = await deleteEvent(event.id);

    result.fold(
      (exception) => emit(EventError(message: exception.toString())),
      (_) {
        emit(const EventDeleted());
        // Reload events after deleting
        add(LoadEvents());
      },
    );
  }

  Future<void> _onRefreshEvents(
    RefreshEvents event,
    Emitter<EventState> emit,
  ) async {
    // Don't emit loading state for refresh to avoid UI flicker
    final result = await getEvents();
    result.fold((exception) {
      List<Event>? currentEvents;
      if (state is EventLoaded) {
        currentEvents = (state as EventLoaded).events;
      } else if (state is EventError) {
        currentEvents = (state as EventError).events;
      }
      emit(
        EventError(
          message: 'Update data gagal: ${exception.toString()}',
          events: currentEvents,
        ),
      );
    }, (events) => emit(EventLoaded(events: events)));
  }

  void _onClearEvents(ClearEvents event, Emitter<EventState> emit) {
    emit(EventInitial());
  }
}
