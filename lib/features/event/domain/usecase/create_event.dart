import 'package:dartz/dartz.dart';
import '../entities/event.dart';
import '../repositories/event_repository.dart';

/// Use case for creating a new event
/// Handles business logic and validation for event creation
class CreateEvent {
  final EventRepository repository;

  CreateEvent(this.repository);

  Future<Either<Exception, Event>> call({
    required String name,
    required String description,
    required String location,
    required String date,
    required String time,
    required String token,
    required int userID,
  }) async {
    return await repository.createEvent(
      name: name,
      description: description,
      location: location,
      date: date,
      time: time,
      token: token,
      userID: userID,
    );
  }
}
