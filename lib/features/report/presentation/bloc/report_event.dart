import 'package:equatable/equatable.dart';

abstract class ReportEvent extends Equatable {
  const ReportEvent();
  @override
  List<Object?> get props => [];
}

class FetchReports extends ReportEvent {}

class ClearReports extends ReportEvent {}

class FetchReportDetail extends ReportEvent {
  final int eventId;
  const FetchReportDetail(this.eventId);
  @override
  List<Object?> get props => [eventId];
}
