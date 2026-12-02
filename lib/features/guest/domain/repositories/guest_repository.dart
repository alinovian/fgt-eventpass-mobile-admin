import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/guest.dart';

/// Repository interface for guest operations
/// Defines contract for data access with error handling via Either
abstract class GuestRepository {
  Future<Either<Exception, List<Guest>>> getAllGuests();
  Future<Either<Exception, List<Guest>>> getGuestsByUserId(int userId);
  Future<Either<Exception, List<Guest>>> getEventParticipants(int eventId);
  Future<Either<Exception, Guest>> getGuestById(int id);
  Future<Either<Exception, Guest>> createGuest(Guest guest, {File? photo});
  Future<Either<Exception, Guest>> updateGuest(Guest guest, {File? photo});
  Future<Either<Exception, void>> deleteGuest(int id);
  Future<Either<Exception, String>> createEventGuest({
    required int eventId,
    required int guestId,
    required int categoryId,
  });

  Future<Either<Exception, List<Guest>>> getPendingGuests(int eventId);
  Future<Either<Exception, void>> validateGuest(
    int ticketId,
    String action, {
    int? categoryId,
  });
}
