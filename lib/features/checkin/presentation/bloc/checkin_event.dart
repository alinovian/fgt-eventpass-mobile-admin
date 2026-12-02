import 'package:equatable/equatable.dart';

abstract class CheckinEvent extends Equatable {
  const CheckinEvent();

  @override
  List<Object?> get props => [];
}

class ScanQRCodeEvent extends CheckinEvent {
  final String qrCode;
  final int eventId;

  const ScanQRCodeEvent(this.qrCode, this.eventId);

  @override
  List<Object?> get props => [qrCode, eventId];
}

class ResetScannerEvent extends CheckinEvent {
  const ResetScannerEvent();
}

class ReinitializeScannerEvent extends CheckinEvent {
  const ReinitializeScannerEvent();
}

class LoadAttendanceDataEvent extends CheckinEvent {
  final int eventId;

  const LoadAttendanceDataEvent(this.eventId);

  @override
  List<Object?> get props => [eventId];
}

class ToggleFlashEvent extends CheckinEvent {
  const ToggleFlashEvent();
}

class ToggleCameraEvent extends CheckinEvent {
  const ToggleCameraEvent();
}

class ManualCheckinEvent extends CheckinEvent {
  final String guestName;
  final int eventId;
  final int? guestId;

  const ManualCheckinEvent({
    required this.guestName,
    required this.eventId,
    this.guestId,
  });

  @override
  List<Object?> get props => [guestName, eventId, guestId];
}

class FaceRecognitionCheckinEvent extends CheckinEvent {
  final String faceEmbedding;
  final int eventId;

  const FaceRecognitionCheckinEvent({
    required this.faceEmbedding,
    required this.eventId,
  });

  @override
  List<Object?> get props => [faceEmbedding, eventId];
}

class SearchParticipantsEvent extends CheckinEvent {
  final int eventId;
  final String? query;

  const SearchParticipantsEvent({required this.eventId, this.query});

  @override
  List<Object?> get props => [eventId, query];
}

class LoadEventParticipantsEvent extends CheckinEvent {
  final int eventId;

  const LoadEventParticipantsEvent(this.eventId);

  @override
  List<Object?> get props => [eventId];
}

class ResetCheckinEvent extends CheckinEvent {
  const ResetCheckinEvent();
}

class ClearScanResultEvent extends CheckinEvent {
  const ClearScanResultEvent();
}

class AttendanceUpdatedEvent extends CheckinEvent {
  final int count;

  const AttendanceUpdatedEvent(this.count);

  @override
  List<Object?> get props => [count];
}
