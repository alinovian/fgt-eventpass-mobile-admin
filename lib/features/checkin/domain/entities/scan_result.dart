import 'attendance_log.dart';
import 'guest_ticket.dart';

/// Entity representing check-in scan result with guest data
class ScanResult {
  final bool success;
  final String message;
  final GuestTicket? guest;
  final AttendanceLog? attendanceLog;

  const ScanResult({
    required this.success,
    required this.message,
    this.guest,
    this.attendanceLog,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScanResult &&
        other.success == success &&
        other.message == message &&
        other.guest == guest &&
        other.attendanceLog == attendanceLog;
  }

  @override
  int get hashCode {
    return success.hashCode ^
        message.hashCode ^
        guest.hashCode ^
        attendanceLog.hashCode;
  }
}
