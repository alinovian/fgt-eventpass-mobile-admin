import 'package:dartz/dartz.dart';
import '../repositories/event_repository.dart';

/// Use case for deleting an event
/// Handles business logic for event deletion
class DeleteEvent {
  final EventRepository repository;

  DeleteEvent(this.repository);

  Future<Either<Exception, void>> call(int id) async {
    return await repository.deleteEvent(id);
  }
}
