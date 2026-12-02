import 'package:equatable/equatable.dart';

abstract class GuestValidationEvent extends Equatable {
  const GuestValidationEvent();

  @override
  @override
  List<Object?> get props => [];
}

class LoadPendingGuests extends GuestValidationEvent {
  final int eventId;

  const LoadPendingGuests(this.eventId);

  @override
  List<Object> get props => [eventId];
}

class ApproveGuest extends GuestValidationEvent {
  final int ticketId;
  final int eventId;
  final int? categoryId;

  const ApproveGuest({
    required this.ticketId,
    required this.eventId,
    this.categoryId,
  });

  @override
  List<Object?> get props => [ticketId, eventId, categoryId];
}

class RejectGuest extends GuestValidationEvent {
  final int ticketId;
  final int eventId; // To reload list

  const RejectGuest({required this.ticketId, required this.eventId});

  @override
  List<Object> get props => [ticketId, eventId];
}
