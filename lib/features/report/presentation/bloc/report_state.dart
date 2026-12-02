import 'package:equatable/equatable.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_detail.dart';

abstract class ReportState extends Equatable {
  const ReportState();
  @override
  List<Object?> get props => [];
}

class ReportInitial extends ReportState {}

class ReportLoading extends ReportState {}

class ReportLoaded extends ReportState {
  final List<Report> reports;
  const ReportLoaded(this.reports);
  @override
  List<Object?> get props => [reports];
}

class ReportError extends ReportState {
  final String message;
  const ReportError(this.message);
  @override
  List<Object?> get props => [message];
}

class ReportDetailLoading extends ReportState {}

class ReportDetailLoaded extends ReportState {
  final ReportDetail reportDetail;
  const ReportDetailLoaded(this.reportDetail);
  @override
  List<Object?> get props => [reportDetail];
}

class ReportDetailError extends ReportState {
  final String message;
  const ReportDetailError(this.message);
  @override
  List<Object?> get props => [message];
}
