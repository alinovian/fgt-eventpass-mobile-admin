import '../entities/scan_result.dart';
import '../repositories/checkin_repository.dart';

/// Use case for QR code scanning check-in
class ScanQRCodeUseCase {
  final CheckinRepository repository;

  ScanQRCodeUseCase({required this.repository});

  Future<ScanResult> call(String qrCode, int eventId) async {
    if (qrCode.isEmpty) {
      return const ScanResult(
        success: false,
        message: 'QR Code tidak boleh kosong',
      );
    }

    if (eventId <= 0) {
      return const ScanResult(success: false, message: 'Event ID tidak valid');
    }

    return await repository.scanQRCode(qrCode, eventId);
  }
}
