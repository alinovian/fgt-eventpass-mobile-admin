/// Entity representing an attendance log entry
class AttendanceLog {
  final int id;
  final int eventGuestId;
  final String scannedTime;
  final DateTime createdAt;
  final bool isFirstScan;

  const AttendanceLog({
    required this.id,
    required this.eventGuestId,
    required this.scannedTime,
    required this.createdAt,
    this.isFirstScan = true,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceLog &&
        other.id == id &&
        other.eventGuestId == eventGuestId &&
        other.scannedTime == scannedTime &&
        other.createdAt == createdAt &&
        other.isFirstScan == isFirstScan;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        eventGuestId.hashCode ^
        scannedTime.hashCode ^
        createdAt.hashCode ^
        isFirstScan.hashCode;
  }
}
