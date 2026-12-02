import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';

/// Use case for creating a new guest
/// Handles business logic for guest creation
class CreateGuest {
  final GuestRepository repository;

  CreateGuest(this.repository);

  Future<Either<Exception, Guest>> call({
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
      id: 0, // temporary id
      userID: userID,
      fullName: fullName,
      affiliation: affiliation,
      email: email,
      phone: phone,
      faceEmbedding: faceEmbedding,
      photoUrl: photoUrl,
    );

    return await repository.createGuest(guest, photo: photo);
  }
}
