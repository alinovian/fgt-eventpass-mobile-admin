import 'package:dartz/dartz.dart';
import '../entities/event.dart';
import '../repositories/event_repository.dart';

/// Use case for retrieving a specific event by ID
/// Handles business logic for fetching single event details
class GetEventById {
  final EventRepository repository;

  GetEventById(this.repository);

  Future<Either<Exception, Event>> call(int id) async {
    return await repository.getEventById(id);
  }
}
