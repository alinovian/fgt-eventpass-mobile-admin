import '../entities/scan_result.dart';
import '../repositories/checkin_repository.dart';

/// Use case for manual check-in by guest name
class ManualCheckinUseCase {
  final CheckinRepository repository;

  ManualCheckinUseCase({required this.repository});

  Future<ScanResult> call(String guestName, int eventId, {int? guestId}) async {
    if (guestName.isEmpty) {
      return const ScanResult(
        success: false,
        message: 'Nama tamu tidak boleh kosong',
      );
    }

    if (eventId <= 0) {
      return const ScanResult(success: false, message: 'Event ID tidak valid');
    }

    return await repository.manualCheckin(guestName, eventId, guestId: guestId);
  }
}
