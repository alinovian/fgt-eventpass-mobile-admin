import 'package:equatable/equatable.dart';
import '../../domain/entities/guest.dart';

/// Base class for all guest-related states
abstract class GuestState extends Equatable {
  const GuestState();

  @override
  List<Object> get props => [];
}

/// Initial state before any guest operation
class GuestInitial extends GuestState {}

/// State when guests are being loaded
class GuestLoading extends GuestState {}

/// State when guests have been successfully loaded
class GuestLoaded extends GuestState {
  final List<Guest> guests;
  final List<Guest> filteredGuests;
  final String searchQuery;
  final bool isFromCache;

  const GuestLoaded({
    required this.guests,
    List<Guest>? filteredGuests,
    this.searchQuery = '',
    this.isFromCache = false,
  }) : filteredGuests = filteredGuests ?? guests;

  // Get displayed guests (filtered or all)
  List<Guest> get displayedGuests =>
      searchQuery.isEmpty ? guests : filteredGuests;

  // Copy with method for state updates
  GuestLoaded copyWith({
    List<Guest>? guests,
    List<Guest>? filteredGuests,
    String? searchQuery,
    bool? isFromCache,
  }) {
    return GuestLoaded(
      guests: guests ?? this.guests,
      filteredGuests: filteredGuests ?? this.filteredGuests,
      searchQuery: searchQuery ?? this.searchQuery,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

  @override
  List<Object> get props => [guests, filteredGuests, searchQuery, isFromCache];
}

/// State when an error occurs during guest operations
class GuestError extends GuestState {
  final String message;

  const GuestError({required this.message});

  @override
  List<Object> get props => [message];
}

class GuestDetailLoading extends GuestState {}

class GuestDetailLoaded extends GuestState {
  final Guest guest;

  const GuestDetailLoaded({required this.guest});

  @override
  List<Object> get props => [guest];
}

/// State when a new guest is being created
class GuestCreating extends GuestState {}

/// State when a new guest has been successfully created
class GuestCreated extends GuestState {
  final Guest guest;

  const GuestCreated({required this.guest});

  @override
  List<Object> get props => [guest];
}

class GuestUpdating extends GuestState {}

class GuestUpdated extends GuestState {
  final Guest guest;

  const GuestUpdated({required this.guest});

  @override
  List<Object> get props => [guest];
}

class GuestDeleting extends GuestState {}

class GuestDeleted extends GuestState {
  final int guestId;

  const GuestDeleted({required this.guestId});

  @override
  List<Object> get props => [guestId];
}

// New states for face recognition
class FaceProcessing extends GuestState {}

class FaceProcessed extends GuestState {
  final String faceEmbedding;
  final bool isValidFace;

  const FaceProcessed({required this.faceEmbedding, required this.isValidFace});

  @override
  List<Object> get props => [faceEmbedding, isValidFace];
}

class FaceProcessingError extends GuestState {
  final String message;

  const FaceProcessingError({required this.message});

  @override
  List<Object> get props => [message];
}

class GuestCreatingWithFace extends GuestState {}

class GuestCreatedWithFace extends GuestState {
  final Guest guest;
  final String? qrCode;

  const GuestCreatedWithFace({required this.guest, this.qrCode});

  @override
  List<Object> get props => [guest, qrCode ?? ''];
}

class QrGenerating extends GuestState {}

class QrGenerated extends GuestState {}

class QrGenerationFailed extends GuestState {
  final String message;

  const QrGenerationFailed({required this.message});

  @override
  List<Object> get props => [message];
}

class EventGuestCreating extends GuestState {}

class EventGuestCreated extends GuestState {
  final String qrCode;

  const EventGuestCreated({required this.qrCode});

  @override
  List<Object> get props => [qrCode];
}
