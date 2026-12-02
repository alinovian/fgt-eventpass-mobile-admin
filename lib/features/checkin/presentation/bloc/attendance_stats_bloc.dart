import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import '../../domain/usecase/get_attendance_stream.dart';
import '../../../checkin/data/data_source/checkin_local_data_source.dart';
import '../../../../core/services/connectivity_service.dart';

// Event
abstract class AttendanceStatsEvent {}

class SubscribeToAttendanceStats extends AttendanceStatsEvent {
  final int eventId;
  SubscribeToAttendanceStats(this.eventId);
}

class SubscribeToAttendanceStatsOffline extends AttendanceStatsEvent {
  final int eventId;
  SubscribeToAttendanceStatsOffline(this.eventId);
}

class AttendanceStatsUpdated extends AttendanceStatsEvent {
  final int count;
  AttendanceStatsUpdated(this.count);
}

// State
class AttendanceStatsState {
  final int attendanceCount;
  final int totalParticipants;
  final bool isOffline;
  final int eventId; // Track which event this state belongs to

  AttendanceStatsState(
    this.attendanceCount, {
    this.totalParticipants = 0,
    this.isOffline = false,
    this.eventId = 0,
  });
}

// Bloc
/// BLoC managing realtime attendance statistics
class AttendanceStatsBloc
    extends Bloc<AttendanceStatsEvent, AttendanceStatsState> {
  final GetAttendanceStreamUseCase getAttendanceStreamUseCase;
  final CheckinLocalDataSource? localDataSource;
  final ConnectivityService? connectivityService;

  AttendanceStatsBloc(
    this.getAttendanceStreamUseCase, {
    this.localDataSource,
    this.connectivityService,
  }) : super(AttendanceStatsState(0)) {
    // Use restartable transformer to cancel previous subscription when new event comes
    on<SubscribeToAttendanceStats>(
      (event, emit) async {
        // Check connectivity
        bool isConnected = true;
        if (connectivityService != null) {
          isConnected = await connectivityService!.isConnected();
        }

        if (!isConnected && localDataSource != null) {
          // Use offline mode - get total participants
          final totalParticipants = await localDataSource!.getTotalParticipants(
            event.eventId,
          );
          await emit.forEach(
            localDataSource!.watchAttendanceCount(event.eventId),
            onData: (int count) => AttendanceStatsState(
              count,
              totalParticipants: totalParticipants,
              isOffline: true,
              eventId: event.eventId,
            ),
          );
        } else {
          // Use online mode (Firebase stream)
          await emit.forEach(
            getAttendanceStreamUseCase(event.eventId),
            onData: (int count) => AttendanceStatsState(
              count,
              isOffline: false,
              eventId: event.eventId,
            ),
          );
        }
      },
      transformer:
          restartable(), // Cancel previous subscription when new event arrives
    );

    on<SubscribeToAttendanceStatsOffline>(
      (event, emit) async {
        if (localDataSource != null) {
          final totalParticipants = await localDataSource!.getTotalParticipants(
            event.eventId,
          );
          await emit.forEach(
            localDataSource!.watchAttendanceCount(event.eventId),
            onData: (int count) => AttendanceStatsState(
              count,
              totalParticipants: totalParticipants,
              isOffline: true,
              eventId: event.eventId,
            ),
          );
        }
      },
      transformer:
          restartable(), // Cancel previous subscription when new event arrives
    );
  }
}
