class ReportDetail {
  final int id;
  final String name;
  final String date;
  final String time;
  final String location;
  final String description;
  final int totalGuests;
  final int totalPresent;
  final int totalAbsent;
  final int percentage;
  final List<AttendanceEntry> attendanceLogs;

  const ReportDetail({
    required this.id,
    required this.name,
    required this.date,
    required this.time,
    required this.location,
    required this.description,
    required this.totalGuests,
    required this.totalPresent,
    required this.totalAbsent,
    required this.percentage,
    required this.attendanceLogs,
  });
}

class AttendanceEntry {
  final String fullName;
  final String category;
  final String affiliation;
  final String scannedTime;

  const AttendanceEntry({
    required this.fullName,
    required this.category,
    required this.affiliation,
    required this.scannedTime,
  });
}
