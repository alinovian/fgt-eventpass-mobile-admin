import 'package:dartz/dartz.dart';
import '../repositories/event_repository.dart';

/// Use case for updating an existing event
/// Handles business logic and validation for event updates
class UpdateEvent {
  final EventRepository repository;

  UpdateEvent(this.repository);

  Future<Either<Exception, void>> call({
    required int id,
    required String name,
    required String description,
    required String location,
    required String date,
    required String time,
    required String token,
  }) async {
    return await repository.updateEvent(id, {
      'name': name,
      'description': description,
      'location': location,
      'date': date,
      'time': time,
      'token': token,
    });
  }
}
