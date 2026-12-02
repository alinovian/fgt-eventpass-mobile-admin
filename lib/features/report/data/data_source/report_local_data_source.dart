import '../../../../core/database/database_helper.dart';
import '../models/report_model.dart';
import '../models/report_detail_model.dart';

abstract class ReportLocalDataSource {
  Future<List<ReportModel>> getLocalReports();
  Future<ReportDetailModel> getLocalReportDetail(int eventId);
}

class ReportLocalDataSourceImpl implements ReportLocalDataSource {
  final DatabaseHelper databaseHelper;

  ReportLocalDataSourceImpl({required this.databaseHelper});

  @override
  Future<List<ReportModel>> getLocalReports() async {
    final db = await databaseHelper.database;

    // Get all events from local DB
    final events = await db.query('events');

    if (events.isEmpty) {
      return [];
    }

    final reports = <ReportModel>[];

    for (final event in events) {
      final eventId = event['id'] as int;

      // Count total guests (tickets) for this event (excluding pending)
      final totalGuestsResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM tickets WHERE eventID = ? AND status != ?',
        [eventId, 'pending'],
      );
      final totalGuests = totalGuestsResult.first['count'] as int;

      // Count total present (tickets with status 'hadir')
      final totalPresentResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM tickets WHERE eventID = ? AND status = ?',
        [eventId, 'hadir'],
      );
      final totalPresent = totalPresentResult.first['count'] as int;

      // Calculate percentage
      final percentage = totalGuests > 0
          ? ((totalPresent / totalGuests) * 100).round()
          : 0;

      reports.add(
        ReportModel(
          id: eventId,
          name: event['name'] as String? ?? 'Unknown Event',
          date: event['date'] as String? ?? '',
          time: event['time'] as String? ?? '',
          totalGuests: totalGuests,
          totalPresent: totalPresent,
          percentage: percentage,
        ),
      );
    }

    print('Generated ${reports.length} reports from local database');
    return reports;
  }

  @override
  Future<ReportDetailModel> getLocalReportDetail(int eventId) async {
    final db = await databaseHelper.database;

    // Get event details
    final eventResult = await db.query(
      'events',
      where: 'id = ?',
      whereArgs: [eventId],
    );

    if (eventResult.isEmpty) {
      throw Exception('Event not found in local database');
    }

    final event = eventResult.first;

    // Count total guests (excluding pending)
    final totalGuestsResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM tickets WHERE eventID = ? AND status != ?',
      [eventId, 'pending'],
    );
    final totalGuests = totalGuestsResult.first['count'] as int;

    // Count total present
    final totalPresentResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM tickets WHERE eventID = ? AND status = ?',
      [eventId, 'hadir'],
    );
    final totalPresent = totalPresentResult.first['count'] as int;

    // Calculate absent
    final totalAbsent = totalGuests - totalPresent;

    // Calculate percentage
    final percentage = totalGuests > 0
        ? ((totalPresent / totalGuests) * 100).round()
        : 0;

    // Get attendance logs (guests who checked in)
    final attendanceLogs = await db.rawQuery(
      '''
      SELECT t.fullName, t.category, t.affiliation, 
             COALESCE(t.scannedAt, aq.scannedTime, 'N/A') as scannedTime
      FROM tickets t
      LEFT JOIN attendance_queue aq ON t.id = aq.ticketID
      WHERE t.eventID = ? AND t.status = ?
      ORDER BY scannedTime DESC
    ''',
      [eventId, 'hadir'],
    );

    final attendanceEntries = attendanceLogs
        .map(
          (log) => AttendanceEntryModel(
            fullName: log['fullName'] as String? ?? 'Unknown',
            category: log['category'] as String? ?? 'Unknown',
            affiliation: log['affiliation'] as String? ?? 'Unknown',
            scannedTime: log['scannedTime'] as String? ?? 'N/A',
          ),
        )
        .toList();

    print('📊 Generated detail report for event $eventId from local database');

    return ReportDetailModel(
      id: eventId,
      name: event['name'] as String? ?? 'Unknown Event',
      date: event['date'] as String? ?? '',
      time: event['time'] as String? ?? '',
      location: event['location'] as String? ?? '',
      description: event['description'] as String? ?? '',
      totalGuests: totalGuests,
      totalPresent: totalPresent,
      totalAbsent: totalAbsent,
      percentage: percentage,
      attendanceLogs: attendanceEntries,
    );
  }
}
