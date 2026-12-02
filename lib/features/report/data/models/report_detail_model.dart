import '../../domain/entities/report_detail.dart';

class ReportDetailModel extends ReportDetail {
  const ReportDetailModel({
    required super.id,
    required super.name,
    required super.date,
    required super.time,
    required super.location,
    required super.description,
    required super.totalGuests,
    required super.totalPresent,
    required super.totalAbsent,
    required super.percentage,
    required super.attendanceLogs,
  });

  factory ReportDetailModel.fromJson(Map<String, dynamic> json) {
    final event = json['event'] as Map<String, dynamic>;
    final stats = json['statistics'] as Map<String, dynamic>;
    final logs = json['attendance_logs'] as List<dynamic>? ?? [];

    return ReportDetailModel(
      id: int.parse(event['id'].toString()),
      name: event['name'] ?? '',
      date: event['date'] ?? '',
      time: event['time'] ?? '',
      location: event['location'] ?? '',
      description: event['description'] ?? '',
      totalGuests: int.parse(stats['total_guests'].toString()),
      totalPresent: int.parse(stats['present'].toString()),
      totalAbsent: int.parse(stats['absent'].toString()),
      percentage: int.parse(stats['percentage'].toString()),
      attendanceLogs: logs
          .map((log) => AttendanceEntryModel.fromJson(log))
          .toList(),
    );
  }
}

class AttendanceEntryModel extends AttendanceEntry {
  const AttendanceEntryModel({
    required super.fullName,
    required super.category,
    required super.affiliation,
    required super.scannedTime,
  });

  factory AttendanceEntryModel.fromJson(Map<String, dynamic> json) {
    return AttendanceEntryModel(
      fullName: json['fullName'] ?? '',
      category: json['category'] ?? '',
      affiliation: json['affiliation'] ?? '',
      scannedTime: json['scannedTime'] ?? '',
    );
  }
}
