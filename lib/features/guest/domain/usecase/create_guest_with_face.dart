import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/guest.dart';
import '../repositories/guest_repository.dart';
import '../../../../core/services/face_recognition_service.dart';

/// Use case for creating guest with face recognition
/// Validates and processes face image before creating guest
class CreateGuestWithFace {
  final GuestRepository repository;
  final FaceRecognitionService faceRecognitionService;

  CreateGuestWithFace({
    required this.repository,
    required this.faceRecognitionService,
  });

  Future<Either<Exception, CreateGuestWithFaceResult>> call({
    required int userID,
    required String fullName,
    required String affiliation,
    required String email,
    required String phone,
    File? photo,
  }) async {
    try {
      String? faceEmbedding;

      // If photo is provided, extract face embedding
      if (photo != null) {
        // Validate face in image
        final isValidFace = await faceRecognitionService
            .validateFaceForRegistration(photo);
        if (!isValidFace) {
          return Left(Exception('Foto wajah tidak terdeteksi dengan baik.'));
          // return Left(Exception(
          //   'Foto wajah tidak terdeteksi dengan baik.\n\nTips:\n• Pastikan wajah terlihat jelas\n• Hindari foto yang terlalu gelap\n• Gunakan foto yang tidak buram\n• Hindari foto grup (hanya 1 orang)'
          // ));
        }

        // Extract face embedding
        faceEmbedding = await faceRecognitionService
            .processFaceAndGenerateEmbedding(photo);
      }

      // Create guest entity
      final guest = Guest(
        id: 0, // Will be set by backend
        userID: userID,
        fullName: fullName,
        affiliation: affiliation,
        email: email,
        phone: phone,
        faceEmbedding: faceEmbedding,
        photoUrl: null, // Will be set by backend
      );

      // Create guest via repository
      final result = await repository.createGuest(guest, photo: photo);

      return result.fold((failure) => Left(failure), (createdGuest) {
        // Generate QR code text (will be used later for QR generation)
        final qrCodeText =
            'GUEST-${createdGuest.id}-${DateTime.now().millisecondsSinceEpoch}';

        return Right(
          CreateGuestWithFaceResult(
            guest: createdGuest,
            qrCodeText: qrCodeText,
          ),
        );
      });
    } catch (e) {
      return Left(
        Exception('Gagal membuat peserta dengan pengenalan wajah: $e'),
      );
    }
  }
}

class CreateGuestWithFaceResult {
  final Guest guest;
  final String qrCodeText;

  CreateGuestWithFaceResult({required this.guest, required this.qrCodeText});
}
