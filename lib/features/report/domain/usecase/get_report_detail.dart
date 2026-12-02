import '../../domain/entities/report_detail.dart';
import '../../domain/repositories/report_repository.dart';

class GetReportDetail {
  final ReportRepository repository;
  GetReportDetail(this.repository);

  Future<ReportDetail> call(int eventId) async {
    return await repository.getReportDetail(eventId);
  }
}
