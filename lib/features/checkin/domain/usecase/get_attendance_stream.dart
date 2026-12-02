import '../repositories/checkin_repository.dart';

/// Use case for getting realtime attendance count stream
class GetAttendanceStreamUseCase {
  final CheckinRepository repository;

  GetAttendanceStreamUseCase(this.repository);

  Stream<int> call(int eventId) {
    return repository.getAttendanceCountStream(eventId);
  }
}
