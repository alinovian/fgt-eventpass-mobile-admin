import '../../../../core/services/connectivity_service.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_detail.dart';
import '../../domain/repositories/report_repository.dart';
import '../data_source/report_local_data_source.dart';
import '../data_source/report_remote_data_source.dart';

class ReportRepositoryImpl implements ReportRepository {
  final ReportRemoteDataSource remoteDataSource;
  final ReportLocalDataSource localDataSource;
  final ConnectivityService connectivityService;

  ReportRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.connectivityService,
  });

  @override
  Future<List<Report>> getReports() async {
    final isOnline = await connectivityService.isConnected();

    if (isOnline) {
      try {
        print('Fetching reports from server...');
        final reports = await remoteDataSource.getReports();

        // Enrich reports with real stats (excluding pending)
        print('Verifying report statistics...');
        final updatedReports = await Future.wait(
          reports.map((report) async {
            try {
              final stats = await remoteDataSource.getRealStats(report.id);
              final totalGuests = stats['total'] ?? 0;
              final totalPresent = stats['present'] ?? 0;
              final percentage = totalGuests > 0
                  ? ((totalPresent / totalGuests) * 100).round()
                  : 0;

              // Return new Report object with updated stats
              return Report(
                id: report.id,
                name: report.name,
                date: report.date,
                time: report.time,
                totalGuests: totalGuests,
                totalPresent: totalPresent,
                percentage: percentage,
              );
            } catch (e) {
              // If stats fetch fails, return original
              return report;
            }
          }),
        );

        return updatedReports;
      } catch (e) {
        print('Failed to fetch reports from server: $e');
        print('Falling back to local database...');
        return await localDataSource.getLocalReports();
      }
    } else {
      print('Offline mode: Using local database for reports');
      return await localDataSource.getLocalReports();
    }
  }

  @override
  Future<ReportDetail> getReportDetail(int eventId) async {
    final isOnline = await connectivityService.isConnected();

    if (isOnline) {
      try {
        print('Fetching report detail from server...');
        final detail = await remoteDataSource.getReportDetail(eventId);

        // Enrich with real stats
        try {
          final stats = await remoteDataSource.getRealStats(eventId);
          final totalGuests = stats['total'] ?? 0;
          final totalPresent = stats['present'] ?? 0;
          final totalAbsent = totalGuests - totalPresent;
          final percentage = totalGuests > 0
              ? ((totalPresent / totalGuests) * 100).round()
              : 0;

          // Return new detail object with updated stats
          // ReportDetail is an entity, we can verify its constructor
          // Assuming ReportDetail extends Report or has similar fields
          return ReportDetail(
            id: detail.id,
            name: detail.name,
            date: detail.date,
            time: detail.time,
            location: detail.location,
            description: detail.description,
            totalGuests: totalGuests,
            totalPresent: totalPresent,
            totalAbsent: totalAbsent,
            percentage: percentage,
            attendanceLogs: detail.attendanceLogs,
          );
        } catch (e) {
          return detail;
        }
      } catch (e) {
        print('Failed to fetch report detail from server: $e');
        print('Falling back to local database...');
        return await localDataSource.getLocalReportDetail(eventId);
      }
    } else {
      print('Offline mode: Using local database for report detail');
      return await localDataSource.getLocalReportDetail(eventId);
    }
  }
}
