import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';

/// Use case for updating an existing guest
/// Handles business logic and validation for guest updates
class UpdateGuest {
  final GuestRepository repository;

  UpdateGuest(this.repository);

  Future<Either<Exception, Guest>> call({
    required int id,
    required int userID,
    required String fullName,
    required String affiliation,
    required String email,
    required String phone,
    String? faceEmbedding,
    String? photoUrl,
    File? photo,
  }) async {
    final guest = Guest(
      id: id,
      userID: userID,
      fullName: fullName,
      affiliation: affiliation,
      email: email,
      phone: phone,
      faceEmbedding: faceEmbedding,
      photoUrl: photoUrl,
    );

    return await repository.updateGuest(guest, photo: photo);
  }
}
