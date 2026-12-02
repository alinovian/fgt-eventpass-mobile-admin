import 'package:equatable/equatable.dart';
import '../../domain/entities/event.dart';

abstract class EventState extends Equatable {
  const EventState();

  @override
  List<Object> get props => [];
}

class EventInitial extends EventState {}

/// State when events are being loaded
class EventLoading extends EventState {}

/// State when events have been successfully loaded
class EventLoaded extends EventState {
  final List<Event> events;

  const EventLoaded({required this.events});

  @override
  List<Object> get props => [events];
}

/// State when an error occurs during event operations
class EventError extends EventState {
  final String message;
  final List<Event>? events;

  const EventError({required this.message, this.events});

  @override
  List<Object> get props => [message, if (events != null) events!];
}

/// State when a single event detail is being loaded
class EventDetailLoading extends EventState {}

/// State when a single event detail has been successfully loaded
class EventDetailLoaded extends EventState {
  final Event event;

  const EventDetailLoaded({required this.event});

  @override
  List<Object> get props => [event];
}

/// State when a new event is being created
class EventCreating extends EventState {
  final List<Event>? events;
  const EventCreating({this.events});
}

/// State when a new event has been successfully created
class EventCreated extends EventState {
  final Event event;

  const EventCreated({required this.event});

  @override
  List<Object> get props => [event];
}

/// State when an event is being updated
class EventUpdating extends EventState {
  final List<Event>? events;
  const EventUpdating({this.events});
}

/// State when an event has been successfully updated
class EventUpdated extends EventState {
  const EventUpdated();
}

/// State when an event is being deleted
class EventDeleting extends EventState {}

/// State when an event has been successfully deleted
class EventDeleted extends EventState {
  const EventDeleted();
}
