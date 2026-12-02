import '../entities/report.dart';
import '../entities/report_detail.dart';

abstract class ReportRepository {
  Future<List<Report>> getReports();
  Future<ReportDetail> getReportDetail(int eventId);
}
