import '../entities/scan_result.dart';
import '../repositories/checkin_repository.dart';

/// Use case for face recognition check-in
class FaceRecognitionCheckinUseCase {
  final CheckinRepository repository;

  FaceRecognitionCheckinUseCase({required this.repository});

  Future<ScanResult> call(String faceEmbedding, int eventId) async {
    if (faceEmbedding.isEmpty) {
      return const ScanResult(
        success: false,
        message: 'Face embedding tidak boleh kosong',
      );
    }

    if (eventId <= 0) {
      return const ScanResult(success: false, message: 'Event ID tidak valid');
    }

    return await repository.faceRecognitionCheckin(faceEmbedding, eventId);
  }
}
