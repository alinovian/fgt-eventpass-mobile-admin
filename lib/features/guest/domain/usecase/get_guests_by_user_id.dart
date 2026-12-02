import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';

/// Use case for retrieving guests filtered by user ID
/// Handles business logic for fetching user-specific guests
class GetGuestsByUserId {
  final GuestRepository repository;

  GetGuestsByUserId(this.repository);

  Future<Either<Exception, List<Guest>>> call(int userId) async {
    return await repository.getGuestsByUserId(userId);
  }
}
