import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/guest_repository.dart';
import 'guest_validation_event.dart';
import 'guest_validation_state.dart';

class GuestValidationBloc
    extends Bloc<GuestValidationEvent, GuestValidationState> {
  final GuestRepository repository;

  GuestValidationBloc({required this.repository})
    : super(GuestValidationInitial()) {
    on<LoadPendingGuests>(_onLoadPendingGuests);
    on<ApproveGuest>(_onApproveGuest);
    on<RejectGuest>(_onRejectGuest);
  }

  Future<void> _onLoadPendingGuests(
    LoadPendingGuests event,
    Emitter<GuestValidationState> emit,
  ) async {
    emit(GuestValidationLoading());
    final result = await repository.getPendingGuests(event.eventId);
    result.fold(
      (failure) => emit(GuestValidationFailure(failure.toString())),
      (guests) => emit(PendingGuestsLoaded(guests)),
    );
  }

  Future<void> _onApproveGuest(
    ApproveGuest event,
    Emitter<GuestValidationState> emit,
  ) async {
    emit(GuestValidationLoading());
    final result = await repository.validateGuest(
      event.ticketId,
      'approve',
      categoryId: event.categoryId,
    );
    result.fold((failure) => emit(GuestValidationFailure(failure.toString())), (
      _,
    ) {
      emit(const GuestValidationActionSuccess('Peserta berhasil disetujui'));
      add(LoadPendingGuests(event.eventId));
    });
  }

  Future<void> _onRejectGuest(
    RejectGuest event,
    Emitter<GuestValidationState> emit,
  ) async {
    emit(GuestValidationLoading());
    final result = await repository.validateGuest(event.ticketId, 'reject');
    result.fold((failure) => emit(GuestValidationFailure(failure.toString())), (
      _,
    ) {
      emit(const GuestValidationActionSuccess('Peserta berhasil ditolak'));
      add(LoadPendingGuests(event.eventId));
    });
  }
}
