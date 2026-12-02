import 'package:dartz/dartz.dart';
import '../repositories/guest_repository.dart';

/// Use case for deleting a guest
/// Handles business logic for guest deletion
class DeleteGuest {
  final GuestRepository repository;

  DeleteGuest(this.repository);

  Future<Either<Exception, void>> call(int id) async {
    return await repository.deleteGuest(id);
  }
}
