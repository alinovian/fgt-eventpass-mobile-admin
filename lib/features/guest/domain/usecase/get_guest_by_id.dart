import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';

/// Use case for retrieving a specific guest by ID
/// Handles business logic for fetching single guest details
class GetGuestById {
  final GuestRepository repository;

  GetGuestById(this.repository);

  Future<Either<Exception, Guest>> call(int id) async {
    return await repository.getGuestById(id);
  }
}
