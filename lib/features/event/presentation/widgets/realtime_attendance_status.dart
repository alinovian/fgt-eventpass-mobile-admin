import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../checkin/domain/usecase/get_attendance_stream.dart';
import '../../../checkin/presentation/bloc/attendance_stats_bloc.dart';
import '../../../checkin/data/data_source/checkin_local_data_source.dart';
import '../../../../core/services/attendance_service.dart';
import '../../../../core/services/connectivity_service.dart';

/// Widget displaying real-time attendance statistics for an event
/// Updates automatically via BLoC stream
class RealtimeAttendanceStatus extends StatefulWidget {
  final int eventId;

  const RealtimeAttendanceStatus({super.key, required this.eventId});

  @override
  State<RealtimeAttendanceStatus> createState() =>
      _RealtimeAttendanceStatusState();
}

class _RealtimeAttendanceStatusState extends State<RealtimeAttendanceStatus> {
  late Future<Map<String, int>> _statsFuture;

  @override
  void initState() {
    super.initState();
    // Cache the future to prevent duplicate API calls when Bloc state updates
    _statsFuture = AttendanceService().getAttendanceStats(widget.eventId);
  }

  @override
  void didUpdateWidget(covariant RealtimeAttendanceStatus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId != oldWidget.eventId) {
      _statsFuture = AttendanceService().getAttendanceStats(widget.eventId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final useCase = RepositoryProvider.of<GetAttendanceStreamUseCase>(
          context,
        );
        final localDataSource = RepositoryProvider.of<CheckinLocalDataSource>(
          context,
        );
        final connectivityService = RepositoryProvider.of<ConnectivityService>(
          context,
        );
        return AttendanceStatsBloc(
          useCase,
          localDataSource: localDataSource,
          connectivityService: connectivityService,
        )..add(SubscribeToAttendanceStats(widget.eventId));
      },
      child: BlocBuilder<AttendanceStatsBloc, AttendanceStatsState>(
        builder: (context, state) {
          int count = state.attendanceCount;
          int totalParticipants = state.totalParticipants;

          // Fallback to FutureBuilder only if totalParticipants is 0 (Online mode usually)
          // This mimics the logic in CheckinScannerPage
          if (totalParticipants == 0) {
            return FutureBuilder<Map<String, int>>(
              future: _statsFuture, // Use cached future
              builder: (context, snapshot) {
                int total = snapshot.data?['total_participants'] ?? 0;
                return _buildStatsRow(count, total);
              },
            );
          }

          return _buildStatsRow(count, totalParticipants);
        },
      ),
    );
  }

  Widget _buildStatsRow(int count, int total) {
    double percent = (total > 0) ? (count / total * 100) : 0;

    return Row(
      children: [
        const Text(
          'Kehadiran:',
          style: TextStyle(
            color: Color(0xFF8F9BB3),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$count',
          style: const TextStyle(
            color: Color(0xFF222B45),
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const Text(
          ' / ',
          style: TextStyle(
            color: Color(0xFF8F9BB3),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        Text(
          '$total',
          style: const TextStyle(
            color: Color(0xFF222B45),
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const Spacer(),
        Text(
          '${percent.toStringAsFixed(0)}%',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}
