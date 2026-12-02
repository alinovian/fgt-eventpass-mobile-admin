import '../../domain/entities/attendance_log.dart';

/// Model for attendance log entries with JSON serialization
class AttendanceLogModel extends AttendanceLog {
  const AttendanceLogModel({
    required super.id,
    required super.eventGuestId,
    required super.scannedTime,
    required super.createdAt,
    super.isFirstScan = true,
  });

  factory AttendanceLogModel.fromJson(Map<String, dynamic> json) {
    return AttendanceLogModel(
      id: json['id'] ?? 0,
      eventGuestId: json['eventGuestID'] ?? 0,
      scannedTime: json['scannedTime'] ?? '',
      createdAt: json['scannedAt'] != null
          ? DateTime.parse(json['scannedAt'])
          : DateTime.now(),
      isFirstScan: json['isFirstScan'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventGuestID': eventGuestId,
      'scannedTime': scannedTime,
      'scannedAt': createdAt.toIso8601String(),
      'isFirstScan': isFirstScan,
    };
  }
}
