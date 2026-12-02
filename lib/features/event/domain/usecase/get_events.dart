import 'package:dartz/dartz.dart';
import '../entities/event.dart';
import '../repositories/event_repository.dart';

/// Use case for retrieving all events
/// Handles business logic for fetching event list
class GetEvents {
  final EventRepository repository;

  GetEvents(this.repository);

  Future<Either<Exception, List<Event>>> call() async {
    return await repository.getEvents();
  }
}
