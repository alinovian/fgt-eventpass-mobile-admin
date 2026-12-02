import 'package:dartz/dartz.dart';
import '../entities/event.dart';

/// Repository interface for event operations
/// Defines contract for data access with error handling via Either
abstract class EventRepository {
  Future<Either<Exception, List<Event>>> getEvents();
  Future<Either<Exception, Event>> getEventById(int id);
  Future<Either<Exception, Event>> createEvent({
    required String name,
    required String description,
    required String location,
    required String date,
    required String time,
    required String token,
    required int userID,
  });
  Future<Either<Exception, void>> updateEvent(
    int id,
    Map<String, dynamic> data,
  );
  Future<Either<Exception, void>> deleteEvent(int id);
}
