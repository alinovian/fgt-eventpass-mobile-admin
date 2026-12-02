import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/guest.dart';
import '../../domain/usecase/get_guests.dart';
import '../../domain/usecase/get_guests_by_user_id.dart';
import '../../domain/usecase/get_event_participants.dart';
import '../../domain/usecase/get_guest_by_id.dart';
import '../../domain/usecase/create_guest.dart';
import '../../domain/usecase/create_guest_with_face.dart';
import '../../domain/usecase/update_guest.dart';
import '../../domain/usecase/delete_guest.dart';
import '../../domain/usecase/generate_qr_codes.dart';
import '../../domain/usecase/create_event_guest.dart';
import '../../../../core/services/face_recognition_service.dart';
import 'guest_event.dart';
import 'guest_state.dart';

/// BLoC for managing guest state and operations
/// Handles CRUD operations, face recognition, and QR code generation
class GuestBloc extends Bloc<GuestEvent, GuestState> {
  final GetGuests getGuests;
  final GetGuestsByUserId getGuestsByUserId;
  final GetEventParticipants getEventParticipants;
  final GetGuestById getGuestById;
  final CreateGuest createGuest;
  final CreateGuestWithFace createGuestWithFace;
  final UpdateGuest updateGuest;
  final DeleteGuest deleteGuest;
  final GenerateIndividualQrUseCase generateIndividualQr;
  final GenerateAllEventQrsUseCase generateAllEventQrs;
  final CreateEventGuest createEventGuest;
  final FaceRecognitionService faceRecognitionService;

  // Cache for event participants
  final Map<int, List<Guest>> _eventParticipantsCache = {};
  final Map<int, DateTime> _cacheTimestamps = {};
  static const Duration _cacheValidDuration = Duration(minutes: 5);

  GuestBloc({
    required this.getGuests,
    required this.getGuestsByUserId,
    required this.getEventParticipants,
    required this.getGuestById,
    required this.createGuest,
    required this.createGuestWithFace,
    required this.updateGuest,
    required this.deleteGuest,
    required this.generateIndividualQr,
    required this.generateAllEventQrs,
    required this.createEventGuest,
    required this.faceRecognitionService,
  }) : super(GuestInitial()) {
    on<LoadGuests>(_onLoadGuests);
    on<LoadGuestsByUserId>(_onLoadGuestsByUserId);
    on<LoadEventParticipants>(_onLoadEventParticipants);
    on<SearchGuests>(_onSearchGuests);
    on<LoadGuestById>(_onLoadGuestById);
    on<CreateGuestRequested>(_onCreateGuest);
    on<CreateGuestWithFaceRequested>(_onCreateGuestWithFace);
    on<ProcessFaceImage>(_onProcessFaceImage);
    on<UpdateGuestRequested>(_onUpdateGuest);
    on<DeleteGuestRequested>(_onDeleteGuest);
    on<RefreshGuests>(_onRefreshGuests);
    on<ClearGuests>(_onClearGuests);
    on<GenerateIndividualQr>(_onGenerateIndividualQr);
    on<GenerateAllEventQrs>(_onGenerateAllEventQrs);
    on<CreateEventGuestRequested>(_onCreateEventGuest);
  }

  Future<void> _onLoadGuests(LoadGuests event, Emitter<GuestState> emit) async {
    emit(GuestLoading());

    final result = await getGuests();
    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (guests) => emit(GuestLoaded(guests: guests)),
    );
  }

  Future<void> _onLoadGuestsByUserId(
    LoadGuestsByUserId event,
    Emitter<GuestState> emit,
  ) async {
    emit(GuestLoading());

    final result = await getGuestsByUserId(event.userId);
    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (guests) => emit(GuestLoaded(guests: guests)),
    );
  }

  Future<void> _onLoadEventParticipants(
    LoadEventParticipants event,
    Emitter<GuestState> emit,
  ) async {
    // Check if we have valid cached data and not forced refresh
    if (!event.forceRefresh && _isCacheValid(event.eventId)) {
      final cachedGuests = _eventParticipantsCache[event.eventId]!;
      emit(GuestLoaded(guests: cachedGuests, isFromCache: true));
      return;
    }

    // Load from API if no cache or forced refresh
    emit(GuestLoading());

    final result = await getEventParticipants(event.eventId);
    result.fold((failure) => emit(GuestError(message: failure.toString())), (
      guests,
    ) {
      // Update cache
      _eventParticipantsCache[event.eventId] = guests;
      _cacheTimestamps[event.eventId] = DateTime.now();

      emit(GuestLoaded(guests: guests, isFromCache: false));
    });
  }

  Future<void> _onLoadGuestById(
    LoadGuestById event,
    Emitter<GuestState> emit,
  ) async {
    emit(GuestDetailLoading());

    final result = await getGuestById(event.id);
    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (guest) => emit(GuestDetailLoaded(guest: guest)),
    );
  }

  Future<void> _onCreateGuest(
    CreateGuestRequested event,
    Emitter<GuestState> emit,
  ) async {
    emit(GuestCreating());

    final result = await createGuest(
      userID: event.userID,
      fullName: event.fullName,
      affiliation: event.affiliation,
      email: event.email,
      phone: event.phone,
      faceEmbedding: event.faceEmbedding,
      photoUrl: event.photoUrl,
      photo: event.photo,
    );

    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (guest) => emit(GuestCreated(guest: guest)),
    );
  }

  Future<void> _onCreateGuestWithFace(
    CreateGuestWithFaceRequested event,
    Emitter<GuestState> emit,
  ) async {
    emit(GuestCreatingWithFace());

    final result = await createGuestWithFace(
      userID: event.userID,
      fullName: event.fullName,
      affiliation: event.affiliation,
      email: event.email,
      phone: event.phone,
      photo: event.photo,
    );

    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (result) => emit(
        GuestCreatedWithFace(guest: result.guest, qrCode: result.qrCodeText),
      ),
    );
  }

  Future<void> _onProcessFaceImage(
    ProcessFaceImage event,
    Emitter<GuestState> emit,
  ) async {
    emit(FaceProcessing());

    try {
      // Validate face first
      final isValidFace = await faceRecognitionService
          .validateFaceForRegistration(event.imageFile);

      if (!isValidFace) {
        emit(
          const FaceProcessingError(
            message: 'Foto wajah tidak terdeteksi dengan baik.',
          ),
          //   message:
          //       'Foto wajah tidak terdeteksi dengan baik.\n\nTips:\n• Pastikan wajah terlihat jelas\n• Hindari foto yang terlalu gelap\n• Gunakan foto yang tidak buram\n• Hindari foto grup (hanya 1 orang)',
          // ),
        );
        return;
      }

      // Extract face embedding
      final faceEmbedding = await faceRecognitionService
          .processFaceAndGenerateEmbedding(event.imageFile);

      emit(FaceProcessed(faceEmbedding: faceEmbedding, isValidFace: true));
    } catch (e) {
      emit(FaceProcessingError(message: 'Pemrosesan wajah gagal: $e'));
    }
  }

  Future<void> _onUpdateGuest(
    UpdateGuestRequested event,
    Emitter<GuestState> emit,
  ) async {
    emit(GuestUpdating());

    final result = await updateGuest(
      id: event.id,
      userID: event.userID,
      fullName: event.fullName,
      affiliation: event.affiliation,
      email: event.email,
      phone: event.phone,
      faceEmbedding: event.faceEmbedding,
      photoUrl: event.photoUrl,
      photo: event.photo,
    );

    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (guest) => emit(GuestUpdated(guest: guest)),
    );
  }

  Future<void> _onDeleteGuest(
    DeleteGuestRequested event,
    Emitter<GuestState> emit,
  ) async {
    emit(GuestDeleting());

    final result = await deleteGuest(event.id);
    result.fold((failure) => emit(GuestError(message: failure.toString())), (
      _,
    ) {
      // Clear cache when guest is deleted to ensure fresh data on next load
      _clearCache();
      emit(GuestDeleted(guestId: event.id));
    });
  }

  Future<void> _onSearchGuests(
    SearchGuests event,
    Emitter<GuestState> emit,
  ) async {
    final currentState = state;
    if (currentState is GuestLoaded) {
      final filteredGuests = _filterGuests(currentState.guests, event.query);
      emit(
        currentState.copyWith(
          searchQuery: event.query,
          filteredGuests: filteredGuests,
        ),
      );
    }
  }

  // Helper method to filter guests based on search query
  List<Guest> _filterGuests(List<Guest> guests, String query) {
    if (query.isEmpty) return guests;

    final lowercaseQuery = query.toLowerCase();
    return guests.where((guest) {
      return guest.fullName.toLowerCase().contains(lowercaseQuery) ||
          guest.affiliation.toLowerCase().contains(lowercaseQuery) ||
          (guest.category?.toLowerCase().contains(lowercaseQuery) ?? false) ||
          guest.email.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  // Helper method to check if cache is valid
  bool _isCacheValid(int eventId) {
    if (!_eventParticipantsCache.containsKey(eventId) ||
        !_cacheTimestamps.containsKey(eventId)) {
      return false;
    }

    final timestamp = _cacheTimestamps[eventId]!;
    return DateTime.now().difference(timestamp) < _cacheValidDuration;
  }

  // Helper method to clear cache
  void _clearCache() {
    _eventParticipantsCache.clear();
    _cacheTimestamps.clear();
  }

  Future<void> _onRefreshGuests(
    RefreshGuests event,
    Emitter<GuestState> emit,
  ) async {
    // Clear cache on manual refresh
    _clearCache();

    // Refresh with previous data if available
    if (state is GuestLoaded) {
      emit(GuestLoading());
      final result = await getGuests();
      result.fold(
        (failure) => emit(GuestError(message: failure.toString())),
        (guests) => emit(GuestLoaded(guests: guests)),
      );
    } else {
      add(LoadGuests());
    }
  }

  void _onClearGuests(ClearGuests event, Emitter<GuestState> emit) {
    _clearCache();
    emit(GuestInitial());
  }

  Future<void> _onGenerateIndividualQr(
    GenerateIndividualQr event,
    Emitter<GuestState> emit,
  ) async {
    try {
      final params = GenerateIndividualQrParams(
        context: event.context,
        guestId: event.guestId,
        guestName: event.guestName,
        activeEventId: event.activeEventId,
        eventName: event.eventName,
        showShareDialog: event.showShareDialog,
      );

      await generateIndividualQr(params);
      // Don't emit QrGenerated to avoid UI rebuild
    } catch (e) {
      emit(QrGenerationFailed(message: e.toString()));
    }
  }

  Future<void> _onGenerateAllEventQrs(
    GenerateAllEventQrs event,
    Emitter<GuestState> emit,
  ) async {
    try {
      final params = GenerateAllEventQrsParams(
        context: event.context,
        eventId: event.eventId,
        eventName: event.eventName,
      );

      await generateAllEventQrs(params);
      // Don't emit QrGenerated to avoid UI rebuild
    } catch (e) {
      emit(QrGenerationFailed(message: e.toString()));
    }
  }

  Future<void> _onCreateEventGuest(
    CreateEventGuestRequested event,
    Emitter<GuestState> emit,
  ) async {
    emit(EventGuestCreating());

    final result = await createEventGuest(
      eventId: event.eventId,
      guestId: event.guestId,
      categoryId: event.categoryId,
    );

    result.fold(
      (failure) => emit(GuestError(message: failure.toString())),
      (qrCode) => emit(EventGuestCreated(qrCode: qrCode)),
    );
  }
}
