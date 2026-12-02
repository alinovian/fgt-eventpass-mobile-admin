import '../entities/guest_ticket.dart';
import '../entities/scan_result.dart';

/// Repository contract for check-in operations
abstract class CheckinRepository {
  Future<ScanResult> scanQRCode(String qrCode, int eventId);
  Future<ScanResult> manualCheckin(
    String guestName,
    int eventId, {
    int? guestId,
  });
  Future<ScanResult> faceRecognitionCheckin(String faceEmbedding, int eventId);
  Future<List<GuestTicket>> searchParticipants(int eventId, {String? query});
  Future<List<GuestTicket>> getEventParticipants(int eventId);
  Stream<int> getAttendanceCountStream(int eventId);
  Future<void> syncOfflineCheckins();
}
