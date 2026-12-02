import 'package:equatable/equatable.dart';
import '../../../domain/entities/guest.dart';

abstract class GuestValidationState extends Equatable {
  const GuestValidationState();

  @override
  List<Object> get props => [];
}

class GuestValidationInitial extends GuestValidationState {}

class GuestValidationLoading extends GuestValidationState {}

class PendingGuestsLoaded extends GuestValidationState {
  final List<Guest> guests;

  const PendingGuestsLoaded(this.guests);

  @override
  List<Object> get props => [guests];
}

class GuestValidationActionSuccess extends GuestValidationState {
  final String message;

  const GuestValidationActionSuccess(this.message);

  @override
  List<Object> get props => [message];
}

class GuestValidationFailure extends GuestValidationState {
  final String message;

  const GuestValidationFailure(this.message);

  @override
  List<Object> get props => [message];
}
