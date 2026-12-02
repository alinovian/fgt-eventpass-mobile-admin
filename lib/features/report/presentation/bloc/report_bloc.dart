import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'report_event.dart';
import 'report_state.dart';
import '../../domain/usecase/get_reports.dart';
import '../../domain/usecase/get_report_detail.dart';

class ReportBloc extends Bloc<ReportEvent, ReportState> {
  final GetReports getReports;
  final GetReportDetail getReportDetail;

  ReportBloc({required this.getReports, required this.getReportDetail})
    : super(ReportInitial()) {
    on<FetchReports>((event, emit) async {
      emit(ReportLoading());
      try {
        final reports = await getReports();
        emit(ReportLoaded(reports));
      } catch (e) {
        emit(ReportError(e.toString()));
      }
    }, transformer: restartable());

    on<ClearReports>((event, emit) {
      emit(ReportInitial());
    });

    on<FetchReportDetail>((event, emit) async {
      emit(ReportDetailLoading());
      try {
        final reportDetail = await getReportDetail(event.eventId);
        emit(ReportDetailLoaded(reportDetail));
      } catch (e) {
        emit(ReportDetailError(e.toString()));
      }
    }, transformer: restartable());
  }
}
