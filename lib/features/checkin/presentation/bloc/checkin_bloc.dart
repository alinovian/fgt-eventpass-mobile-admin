import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../domain/usecase/scan_qr_code.dart';
import '../../domain/usecase/manual_checkin.dart';
import '../../domain/usecase/face_recognition_checkin.dart';
import '../../domain/usecase/search_participants.dart';
import 'checkin_event.dart';
import 'checkin_state.dart';
import '../../domain/usecase/get_attendance_stream.dart';

/// BLoC managing QR/manual/face recognition check-in flow
class CheckinBloc extends Bloc<CheckinEvent, CheckinState> {
  final ScanQRCodeUseCase scanQRCodeUseCase;
  final ManualCheckinUseCase manualCheckinUseCase;
  final FaceRecognitionCheckinUseCase faceRecognitionCheckinUseCase;
  final SearchParticipantsUseCase searchParticipantsUseCase;
  final GetAttendanceStreamUseCase getAttendanceStreamUseCase;

  // MobileScannerController untuk mengelola flash dan camera
  MobileScannerController? _scannerController;

  // Flag to prevent multiple scans
  bool _isProcessingQRCode = false;

  // Flag to prevent scanning while popup is shown
  bool _isPopupShown = false;

  // Debounce mechanism to prevent duplicate events
  DateTime? _lastEventTime;
  static const Duration _eventCooldown = Duration(milliseconds: 500);

  StreamSubscription<int>? _attendanceSubscription;

  CheckinBloc({
    required this.scanQRCodeUseCase,
    required this.manualCheckinUseCase,
    required this.faceRecognitionCheckinUseCase,
    required this.searchParticipantsUseCase,
    required this.getAttendanceStreamUseCase,
  }) : super(const CheckinReady()) {
    on<ScanQRCodeEvent>(_onScanQRCode);
    on<ResetScannerEvent>(_onResetScanner);
    on<ReinitializeScannerEvent>(_onReinitializeScanner);
    on<LoadAttendanceDataEvent>(_onLoadAttendanceData);
    on<ToggleFlashEvent>(_onToggleFlash);
    on<ToggleCameraEvent>(_onToggleCamera);
    on<ManualCheckinEvent>(_onManualCheckin);
    on<FaceRecognitionCheckinEvent>(_onFaceRecognitionCheckin);
    on<SearchParticipantsEvent>(_onSearchParticipants);
    on<AttendanceUpdatedEvent>(_onAttendanceUpdated);
  }

  Future<void> _onScanQRCode(
    ScanQRCodeEvent event,
    Emitter<CheckinState> emit,
  ) async {
    // Prevent multiple scans or scanning while popup is shown
    if (_isProcessingQRCode || _isPopupShown) {
      return;
    }

    _isProcessingQRCode = true;
    emit(const CheckinScanning());

    try {
      final result = await scanQRCodeUseCase(event.qrCode, event.eventId);

      if (result.success) {
        _isPopupShown = true; // Set flag saat popup akan ditampilkan
        emit(CheckinScanSuccess(result));
      } else {
        emit(CheckinScanError(result.message));
      }
    } catch (e) {
      emit(
        CheckinScanError(
          'Terjadi kesalahan saat memproses QR Code: ${e.toString()}',
        ),
      );
    } finally {
      // Reset flag after processing is complete
      _isProcessingQRCode = false;
    }
  }

  void _onResetScanner(ResetScannerEvent event, Emitter<CheckinState> emit) {
    // Reset all flags
    _isProcessingQRCode = false;
    _isPopupShown = false;

    // Maintain flash state and camera facing when resetting scanner
    final currentState = state is CheckinReady
        ? state as CheckinReady
        : const CheckinReady();

    // Increment rebuildKey to force MobileScanner widget rebuild
    final newRebuildKey = currentState.rebuildKey + 1;

    emit(
      CheckinReady(
        isFlashOn: currentState.isFlashOn,
        cameraFacing: currentState.cameraFacing,
        rebuildKey: newRebuildKey,
      ),
    );
  }

  Future<void> _onReinitializeScanner(
    ReinitializeScannerEvent event,
    Emitter<CheckinState> emit,
  ) async {
    final currentState = state is CheckinReady
        ? state as CheckinReady
        : const CheckinReady();

    // Force dispose existing controller
    if (_scannerController != null) {
      try {
        await _scannerController!.dispose();
      } catch (e) {
        // Jika gagal dispose, tetap lanjutkan
      }
      _scannerController = null;
    }

    // Small delay to ensure cleanup
    await Future.delayed(const Duration(milliseconds: 100));

    // Emit ready state with incremented rebuild key to force widget recreation
    emit(
      CheckinReady(
        isFlashOn: currentState.isFlashOn,
        cameraFacing: currentState.cameraFacing,
        rebuildKey: currentState.rebuildKey + 1,
      ),
    );
  }

  void _onToggleFlash(
    ToggleFlashEvent event,
    Emitter<CheckinState> emit,
  ) async {
    // Toggle flash state dan update controller jika ada
    final currentState = state is CheckinReady
        ? state as CheckinReady
        : const CheckinReady();
    final newFlashState = !currentState.isFlashOn;

    // Update controller torch jika tersedia
    if (_scannerController != null) {
      try {
        await _scannerController!.toggleTorch();
      } catch (e) {
        // Jika gagal toggle torch, tetap update state
      }
    }

    emit(
      CheckinReady(
        isFlashOn: newFlashState,
        cameraFacing: currentState.cameraFacing,
        rebuildKey: currentState.rebuildKey,
      ),
    );
  }

  void _onToggleCamera(
    ToggleCameraEvent event,
    Emitter<CheckinState> emit,
  ) async {
    // Toggle camera facing dan update controller jika ada
    final currentState = state is CheckinReady
        ? state as CheckinReady
        : const CheckinReady();
    final newCameraFacing = currentState.cameraFacing == CameraFacing.back
        ? CameraFacing.front
        : CameraFacing.back;

    // Dispose controller lama dan buat yang baru dengan camera facing berbeda
    if (_scannerController != null) {
      try {
        await _scannerController!.dispose();
        _scannerController = null;
      } catch (e) {
        // Jika gagal dispose, tetap lanjutkan
      }
    }

    // Buat controller baru dengan camera facing yang baru
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: newCameraFacing,
      torchEnabled: currentState.isFlashOn,
    );

    emit(
      CheckinReady(
        isFlashOn: currentState.isFlashOn,
        cameraFacing: newCameraFacing,
        rebuildKey: currentState.rebuildKey + 1,
      ),
    );
  }

  // Method untuk mendapatkan atau membuat scanner controller
  MobileScannerController getScannerController() {
    if (_scannerController == null) {
      final currentState = state is CheckinReady
          ? state as CheckinReady
          : const CheckinReady();
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        facing: currentState.cameraFacing,
        torchEnabled: currentState.isFlashOn,
      );
    }
    return _scannerController!;
  }

  @override
  Future<void> close() {
    _attendanceSubscription?.cancel();
    _scannerController?.dispose();
    return super.close();
  }

  Future<void> _onLoadAttendanceData(
    LoadAttendanceDataEvent event,
    Emitter<CheckinState> emit,
  ) async {
    await _attendanceSubscription?.cancel();
    _attendanceSubscription = getAttendanceStreamUseCase(event.eventId).listen(
      (count) {
        add(AttendanceUpdatedEvent(count));
      },
      onError: (error) {
        // Error listening to attendance stream
      },
    );
  }

  void _onAttendanceUpdated(
    AttendanceUpdatedEvent event,
    Emitter<CheckinState> emit,
  ) {
    // Keep total capacity dynamic or fetch from event details if needed
    // For now, assuming totalCapacity is available or handled elsewhere.
    // If not, we might need to fetch event details too.
    // Assuming 0 for capacity if not available, or keep previous state's capacity?

    int currentCapacity = 0;
    if (state is CheckinAttendanceLoaded) {
      currentCapacity = (state as CheckinAttendanceLoaded).totalCapacity;
    }

    emit(
      CheckinAttendanceLoaded(
        attendanceCount: event.count,
        totalCapacity: currentCapacity > 0 ? currentCapacity : 0, // Placeholder
      ),
    );
  }

  Future<void> _onManualCheckin(
    ManualCheckinEvent event,
    Emitter<CheckinState> emit,
  ) async {
    emit(const CheckinProcessing('manual'));

    try {
      final result = await manualCheckinUseCase(
        event.guestName,
        event.eventId,
        guestId: event.guestId,
      );

      if (result.success) {
        _isPopupShown = true; // Set flag saat popup akan ditampilkan
        emit(CheckinManualSuccess(result)); // Use specific manual success state
      } else {
        emit(CheckinScanError(result.message));
      }
    } catch (e) {
      emit(CheckinScanError('Terjadi kesalahan: ${e.toString()}'));
    }
  }

  Future<void> _onFaceRecognitionCheckin(
    FaceRecognitionCheckinEvent event,
    Emitter<CheckinState> emit,
  ) async {
    // Prevent processing if popup is shown or already processing
    if (_isPopupShown || _isProcessingQRCode) {
      // Face recognition blocked - popup shown or processing
      return;
    }

    // Debounce mechanism - prevent rapid fire events
    final now = DateTime.now();
    if (_lastEventTime != null &&
        now.difference(_lastEventTime!) < _eventCooldown) {
      return;
    }
    _lastEventTime = now;

    _isProcessingQRCode = true;
    _isPopupShown = true; // Prevent any other scans
    emit(const CheckinProcessing('face'));

    try {
      final result = await faceRecognitionCheckinUseCase(
        event.faceEmbedding,
        event.eventId,
      );

      if (result.success) {
        // Emit face-specific success state
        emit(CheckinFaceSuccess(result));
        // Keep flags true until popup is dismissed
      } else {
        // Face recognition checkin failed
        _isProcessingQRCode = false;
        _isPopupShown = false;
        emit(CheckinScanError(result.message));
      }
    } catch (e) {
      // Face recognition checkin error
      _isProcessingQRCode = false;
      _isPopupShown = false;

      // Convert all face-related errors to CheckinScanError for unified handling
      String errorMessage = e.toString();
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.substring('Exception: '.length);
      }
      if (errorMessage.contains('Pemrosesan wajah gagal:')) {
        errorMessage = errorMessage.replaceAll('Pemrosesan wajah gagal: ', '');
      }
      // Handle specific face detection errors
      if (errorMessage.contains('Tidak ada wajah yang terdeteksi')) {
        errorMessage =
            'Tidak ada wajah yang terdeteksi pada gambar. Pastikan gambar berisi wajah yang jelas.';
      }

      emit(CheckinScanError(errorMessage));
    }
  }

  Future<void> _onSearchParticipants(
    SearchParticipantsEvent event,
    Emitter<CheckinState> emit,
  ) async {
    emit(const CheckinLoading());

    try {
      final participants = await searchParticipantsUseCase(
        event.eventId,
        query: event.query,
      );
      emit(
        ParticipantsLoaded(
          participants: participants,
          searchQuery: event.query,
        ),
      );
    } catch (e) {
      emit(ParticipantsError('Gagal memuat data peserta: ${e.toString()}'));
    }
  }
}
