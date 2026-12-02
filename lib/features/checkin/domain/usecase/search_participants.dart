import '../entities/guest_ticket.dart';
import '../repositories/checkin_repository.dart';

/// Use case for searching event participants
class SearchParticipantsUseCase {
  final CheckinRepository repository;

  SearchParticipantsUseCase({required this.repository});

  Future<List<GuestTicket>> call(int eventId, {String? query}) async {
    if (eventId <= 0) {
      return [];
    }

    return await repository.searchParticipants(eventId, query: query);
  }
}
