import 'package:equatable/equatable.dart';

abstract class EventEvent extends Equatable {
  const EventEvent();

  @override
  List<Object> get props => [];
}

class LoadEvents extends EventEvent {}

/// Event to load a specific event by ID
class LoadEventById extends EventEvent {
  final int id;

  const LoadEventById({required this.id});

  @override
  List<Object> get props => [id];
}

/// Event to request creation of a new event
class CreateEventRequested extends EventEvent {
  final String name;
  final String description;
  final String location;
  final String date;
  final String time;
  final String token;
  final int userID;

  const CreateEventRequested({
    required this.name,
    required this.description,
    required this.location,
    required this.date,
    required this.time,
    required this.token,
    required this.userID,
  });

  @override
  @override
  List<Object> get props => [
    name,
    description,
    location,
    date,
    time,
    token,
    userID,
  ];
}

/// Event to refresh the event list
class RefreshEvents extends EventEvent {}

/// Event to clear all event data from state
class ClearEvents extends EventEvent {}

/// Event to request update of an existing event
class UpdateEventRequested extends EventEvent {
  final int id;
  final String name;
  final String description;
  final String location;
  final String date;
  final String time;
  final String token;

  const UpdateEventRequested({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.date,
    required this.time,
    required this.token,
  });

  @override
  List<Object> get props => [
    id,
    name,
    description,
    location,
    date,
    time,
    token,
  ];
}

/// Event to request deletion of an event
class DeleteEventRequested extends EventEvent {
  final int id;

  const DeleteEventRequested({required this.id});

  @override
  List<Object> get props => [id];
}
