import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';

/// Use case for retrieving all guests
/// Handles business logic for fetching complete guest list
class GetGuests {
  final GuestRepository repository;

  GetGuests(this.repository);

  Future<Either<Exception, List<Guest>>> call() async {
    return await repository.getAllGuests();
  }
}
