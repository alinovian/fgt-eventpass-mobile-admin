import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/face_recognition_service.dart';
import 'face_recognition_event.dart';
import 'face_recognition_state.dart';

/// BLoC managing camera for face recognition check-in
class FaceRecognitionBloc
    extends Bloc<FaceRecognitionEvent, FaceRecognitionState> {
  CameraController? _cameraController;
  final FaceRecognitionService _faceService = FaceRecognitionService();
  CameraLensDirection _currentLensDirection = CameraLensDirection.back;
  bool _isFlashOn = false;
  bool _isProcessing = false; // Track if currently processing
  int _rebuildKey = 0; // Track rebuild key for forcing widget recreation

  FaceRecognitionBloc() : super(const CameraInitial()) {
    on<InitializeCameraEvent>(_onInitializeCamera);
    on<CaptureAndProcessFaceEvent>(_onCaptureAndProcessFace);
    on<ToggleCameraFacingEvent>(_onToggleCameraFacing);
    on<ToggleCameraFlashEvent>(_onToggleFlash);
    on<DisposeCameraEvent>(_onDisposeCamera);
    on<ReinitializeCameraEvent>(_onReinitializeCamera);
    on<ResetCameraStateEvent>(_onResetCameraState);
  }

  Future<void> _onInitializeCamera(
    InitializeCameraEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    try {
      // Initialize face recognition service with error handling
      try {
        await _faceService.initialize();
      } catch (e) {
        // Continue without face service if initialization fails
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        emit(const CameraError('Tidak ada kamera yang tersedia'));
        return;
      }

      // Use selected camera direction
      CameraDescription selectedCamera;
      try {
        selectedCamera = cameras.firstWhere(
          (camera) => camera.lensDirection == _currentLensDirection,
        );
      } catch (e) {
        // Fallback to first available camera
        selectedCamera = cameras.first;
        _currentLensDirection = selectedCamera.lensDirection;
      }

      _cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      emit(
        CameraInitialized(
          _cameraController!,
          lensDirection: _currentLensDirection,
          isFlashOn: _isFlashOn,
          rebuildKey: _rebuildKey,
        ),
      );
    } catch (e) {
      emit(CameraError('Gagal menginisialisasi kamera: ${e.toString()}'));
    }
  }

  Future<void> _onCaptureAndProcessFace(
    CaptureAndProcessFaceEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      emit(const FaceProcessingError('Kamera belum siap'));
      return;
    }

    // Prevent double processing
    if (_isProcessing) {
      return;
    }

    _isProcessing = true;

    try {
      // Capture image
      final XFile image = await _cameraController!.takePicture();
      final File imageFile = File(image.path);

      // Note: Preview is paused by takePicture(), we will re-initialize it on reset.
      // Removed incorrect stopImageStream call that was causing BufferQueue errors.

      try {
        // Process face and generate embedding using FaceRecognitionService
        final faceEmbedding = await _faceService
            .processFaceAndGenerateEmbedding(imageFile);

        // Note: We do NOT delete the image here anymore, because we want to show it in the UI.
        // It should be cleaned up when resetting the camera or disposing.
        emit(
          FaceProcessingSuccess(
            faceEmbedding,
            imageFile,
            lensDirection: _currentLensDirection,
          ),
        );
        // Don't reset _isProcessing here - let ResetCameraState handle it
      } catch (e) {
        // Clean up temporary file on error
        if (await imageFile.exists()) {
          await imageFile.delete();
        }
        rethrow;
      }

      // Don't auto-reset after success - let manual reset handle it
      // This prevents conflicts with the manual reset triggered by popup
    } catch (e) {
      _isProcessing = false; // Reset on error
      // Clean up temporary file if exists
      try {
        final tempPath = '${Directory.systemTemp.path}/face_capture_temp.jpg';
        final tempFile = File(tempPath);
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}

      // Parse and emit user-friendly error message
      String errorMessage = e.toString();

      // Remove "Exception: " prefix if exists
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.substring('Exception: '.length);
      }

      // Remove nested "Pemrosesan wajah gagal: " if exists
      if (errorMessage.contains('Pemrosesan wajah gagal: Exception: ')) {
        errorMessage = errorMessage.replaceAll(
          'Pemrosesan wajah gagal: Exception: ',
          '',
        );
      } else if (errorMessage.contains('Pemrosesan wajah gagal: ')) {
        errorMessage = errorMessage.replaceAll('Pemrosesan wajah gagal: ', '');
      }

      // Emit error but don't auto-reset - let manual reset handle it
      // This prevents camera switching and maintains current state
      emit(FaceProcessingError(errorMessage));

      // DON'T auto-reset or emit initialized state here
      // Let ResetCameraStateEvent handle proper reset to avoid conflicts
    }
  }

  Future<void> _onToggleCameraFacing(
    ToggleCameraFacingEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    try {
      // Toggle camera direction
      _currentLensDirection = _currentLensDirection == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;

      // Reset flash when switching to front camera (front camera usually doesn't have flash)
      if (_currentLensDirection == CameraLensDirection.front) {
        _isFlashOn = false;
      }

      // Dispose current controller
      await _cameraController?.dispose();
      _cameraController = null;

      // Increment rebuild key for camera switch
      _rebuildKey++;

      // Reinitialize camera with new direction
      add(const InitializeCameraEvent());
    } catch (e) {
      emit(CameraError('Gagal mengganti kamera: ${e.toString()}'));
    }
  }

  Future<void> _onToggleFlash(
    ToggleCameraFlashEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      // Only allow flash for back camera
      if (_currentLensDirection == CameraLensDirection.back) {
        _isFlashOn = !_isFlashOn;
        await _cameraController!.setFlashMode(
          _isFlashOn ? FlashMode.torch : FlashMode.off,
        );
        emit(
          CameraInitialized(
            _cameraController!,
            lensDirection: _currentLensDirection,
            isFlashOn: _isFlashOn,
            rebuildKey: _rebuildKey,
          ),
        );
      }
    } catch (e) {
      // Flash not supported, ignore error
    }
  }

  Future<void> _onDisposeCamera(
    DisposeCameraEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    try {
      // Turn off flash before disposing
      if (_cameraController != null &&
          _cameraController!.value.isInitialized &&
          _isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
      }
    } catch (e) {
      // Ignore flash errors during dispose
    }

    // Dispose camera controller
    try {
      await _cameraController?.dispose();
    } catch (e) {
      // Ignore errors during dispose
    }

    _cameraController = null;
    _faceService.dispose();
    emit(const CameraInitial());
  }

  Future<void> _onReinitializeCamera(
    ReinitializeCameraEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    // Reinitializing camera after successful check-in...

    try {
      // Always dispose current controller first to prevent BufferQueue issues
      if (_cameraController != null) {
        // Force disposing camera controller for clean reinit...
        try {
          await _cameraController!.dispose();
        } catch (e) {
          // Ignore errors during dispose
        }
        _cameraController = null;
      }

      // Wait longer for complete cleanup
      await Future.delayed(const Duration(milliseconds: 500));

      // Increment rebuild key for reinitialization
      _rebuildKey++;

      // Always reinitialize from scratch for stability
      // Starting fresh camera initialization...
      add(const InitializeCameraEvent());
    } catch (e) {
      // Error during camera reinitialization: $e
      // Force clean reinit on error
      _cameraController = null;
      _rebuildKey++;
      add(const InitializeCameraEvent());
    }
  }

  Future<void> _onResetCameraState(
    ResetCameraStateEvent event,
    Emitter<FaceRecognitionState> emit,
  ) async {
    // Resetting camera state from ${state.runtimeType}...

    // Clean up captured image if exists in state
    if (state is FaceProcessingSuccess) {
      final successState = state as FaceProcessingSuccess;
      try {
        if (await successState.capturedImage.exists()) {
          await successState.capturedImage.delete();
        }
      } catch (e) {
        // Ignore errors during captured image deletion
      }
    }

    // ALWAYS reset processing flag
    _isProcessing = false;

    // Dispose current controller to ensure clean state
    if (_cameraController != null) {
      try {
        await _cameraController!.dispose();
      } catch (e) {
        // Ignore errors during dispose
      }
      _cameraController = null;
    }

    // Force full re-initialization to ensure preview surface is recreated correctly
    // This fixes the "frozen camera" issue where resumePreview fails after widget unmount
    add(const InitializeCameraEvent());

    // Emit initial state temporarily to show loading
    emit(const CameraInitial());
  }

  @override
  Future<void> close() async {
    // Ensure cleanup on bloc close
    try {
      if (_cameraController != null &&
          _cameraController!.value.isInitialized &&
          _isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
      }
    } catch (e) {
      // Ignore errors turning off flash in close
    }

    try {
      await _cameraController?.dispose();
    } catch (e) {
      // Ignore errors disposing camera in close
    }

    _cameraController = null;
    _faceService.dispose();
    return super.close();
  }
}
