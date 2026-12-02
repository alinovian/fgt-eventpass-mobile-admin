import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';

/// Use case for retrieving event participants (guests with tickets)
/// Handles business logic for fetching event attendees
class GetEventParticipants {
  final GuestRepository repository;

  GetEventParticipants(this.repository);

  Future<Either<Exception, List<Guest>>> call(int eventId) async {
    return await repository.getEventParticipants(eventId);
  }
}
