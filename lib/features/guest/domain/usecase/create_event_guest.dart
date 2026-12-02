import 'package:dartz/dartz.dart';
import '../repositories/guest_repository.dart';

/// Use case for creating event-guest relationship (ticket)
/// Returns QR code for the created ticket
class CreateEventGuest {
  final GuestRepository repository;

  CreateEventGuest(this.repository);

  Future<Either<Exception, String>> call({
    required int eventId,
    required int guestId,
    required int categoryId,
  }) async {
    return await repository.createEventGuest(
      eventId: eventId,
      guestId: guestId,
      categoryId: categoryId,
    );
  }
}
