import 'package:equatable/equatable.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../domain/entities/guest_ticket.dart';
import '../../domain/entities/scan_result.dart';

abstract class CheckinState extends Equatable {
  const CheckinState();

  @override
  List<Object?> get props => [];
}

class CheckinInitial extends CheckinState {
  const CheckinInitial();
}

class CheckinReady extends CheckinState {
  final bool isFlashOn;
  final CameraFacing cameraFacing;
  final int rebuildKey; // Add rebuild key to force widget recreation

  const CheckinReady({
    this.isFlashOn = false,
    this.cameraFacing = CameraFacing.back,
    this.rebuildKey = 0,
  });

  @override
  List<Object?> get props => [isFlashOn, cameraFacing, rebuildKey];
}

class CheckinLoading extends CheckinState {
  const CheckinLoading();
}

class CheckinScanning extends CheckinState {
  const CheckinScanning();
}

class CheckinAttendanceLoaded extends CheckinState {
  final int attendanceCount;
  final int totalCapacity;

  const CheckinAttendanceLoaded({
    required this.attendanceCount,
    required this.totalCapacity,
  });

  @override
  List<Object?> get props => [attendanceCount, totalCapacity];
}

class CheckinScanSuccess extends CheckinState {
  final ScanResult scanResult;

  const CheckinScanSuccess(this.scanResult);

  @override
  List<Object?> get props => [scanResult];
}

class CheckinScanError extends CheckinState {
  final String message;

  const CheckinScanError(this.message);

  @override
  List<Object?> get props => [message];
}

class ParticipantsLoaded extends CheckinState {
  final List<GuestTicket> participants;
  final String? searchQuery;

  const ParticipantsLoaded({required this.participants, this.searchQuery});

  @override
  List<Object?> get props => [participants, searchQuery];
}

class ParticipantsError extends CheckinState {
  final String message;

  const ParticipantsError(this.message);

  @override
  List<Object?> get props => [message];
}

class CheckinProcessing extends CheckinState {
  final String type; // 'qr', 'manual', 'face'

  const CheckinProcessing(this.type);

  @override
  List<Object?> get props => [type];
}

// Face-specific success state to differentiate from QR success
class CheckinFaceSuccess extends CheckinState {
  final ScanResult scanResult;

  const CheckinFaceSuccess(this.scanResult);

  @override
  List<Object?> get props => [scanResult];
}

// Manual check-in specific success state
class CheckinManualSuccess extends CheckinState {
  final ScanResult scanResult;

  const CheckinManualSuccess(this.scanResult);

  @override
  List<Object?> get props => [scanResult];
}
