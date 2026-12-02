import 'package:camera/camera.dart';
// import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/checkin_bloc.dart';
import '../bloc/checkin_event.dart';
import '../bloc/checkin_state.dart';
import '../bloc/face_recognition_bloc.dart';
import '../bloc/face_recognition_event.dart';
import '../bloc/face_recognition_state.dart';
import '../widgets/success_popup_face.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/widgets/animated_success_dialog.dart';

/// Page for face recognition check-in with camera
class FaceRecognitionPage extends StatelessWidget {
  final int eventId;
  final String eventName;

  const FaceRecognitionPage({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          FaceRecognitionBloc()..add(const InitializeCameraEvent()),
      child: _FaceRecognitionLifecycleWrapper(
        eventId: eventId,
        eventName: eventName,
      ),
    );
  }
}

// Lifecycle wrapper to handle proper disposal
class _FaceRecognitionLifecycleWrapper extends StatefulWidget {
  final int eventId;
  final String eventName;

  const _FaceRecognitionLifecycleWrapper({
    required this.eventId,
    required this.eventName,
  });

  @override
  State<_FaceRecognitionLifecycleWrapper> createState() =>
      _FaceRecognitionLifecycleWrapperState();
}

class _FaceRecognitionLifecycleWrapperState
    extends State<_FaceRecognitionLifecycleWrapper> {
  FaceRecognitionBloc? _bloc;

  @override
  void initState() {
    super.initState();
    // Store reference to bloc in initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _bloc = context.read<FaceRecognitionBloc>();
      }
    });
  }

  @override
  void dispose() {
    // Use stored bloc reference instead of context.read
    _bloc?.add(const DisposeCameraEvent());
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    // Use stored bloc reference
    _bloc?.add(const DisposeCameraEvent());

    // Give time for disposal to complete
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: FaceRecognitionView(
        eventId: widget.eventId,
        eventName: widget.eventName,
      ),
    );
  }
}

// Separate StatelessWidget for the camera view
class FaceRecognitionView extends StatelessWidget {
  final int eventId;
  final String eventName;

  const FaceRecognitionView({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  void _resumeScanning(BuildContext context) {
    // ONLY reset CheckinBloc flags - same as QR Scanner pattern
    context.read<CheckinBloc>().add(const ResetScannerEvent());

    // Reset camera to clean state without disposing controller
    context.read<FaceRecognitionBloc>().add(const ResetCameraStateEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              height: 56,
              color: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.only(left: 2, right: 2),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                      ),
                      onPressed: () async {
                        // Dispose camera before navigating back
                        context.read<FaceRecognitionBloc>().add(
                          const DisposeCameraEvent(),
                        );
                        await Future.delayed(const Duration(milliseconds: 300));
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Face Recognition',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    // Flash Toggle
                    BlocBuilder<FaceRecognitionBloc, FaceRecognitionState>(
                      builder: (context, state) {
                        final isFlashOn = state is CameraInitialized
                            ? state.isFlashOn
                            : false;
                        final lensDirection = state is CameraInitialized
                            ? state.lensDirection
                            : CameraLensDirection.back;
                        final isFlashAvailable =
                            lensDirection == CameraLensDirection.back;

                        return IconButton(
                          icon: Icon(
                            isFlashOn ? Icons.flash_on : Icons.flash_off,
                            color: isFlashAvailable
                                ? Colors.white
                                : Colors.grey,
                          ),
                          onPressed: isFlashAvailable
                              ? () {
                                  context.read<FaceRecognitionBloc>().add(
                                    const ToggleCameraFlashEvent(),
                                  );
                                }
                              : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            // Camera Content - SINGLE BlocConsumer like QR Scanner (NO NESTED!)
            Expanded(
              child: BlocConsumer<CheckinBloc, CheckinState>(
                listener: (context, state) {
                  // Handle ONLY face-specific success state
                  if (state is CheckinFaceSuccess) {
                    // Use Face Recognition specific popup
                    Future.microtask(() {
                      if (context.mounted) {
                        Navigator.of(context)
                            .push(
                              HeroDialogRoute(
                                barrierDismissible: false,
                                builder: (dialogContext) => SuccessPopupFace(
                                  guestName:
                                      state.scanResult.guest?.fullName ??
                                      'Tamu',
                                  category:
                                      state.scanResult.guest?.category ??
                                      'Umum',
                                  affiliation:
                                      state.scanResult.guest?.affiliation,
                                  onScanAgain: () {
                                    // onScanAgain will NOT resume here
                                    // Let .then() handle it to avoid double execution
                                  },
                                ),
                              ),
                            )
                            .then((_) {
                              // Handle when dialog is dismissed by ANY means (button or back button)
                              // This ensures single execution regardless of how popup was closed
                              if (context.mounted) {
                                _resumeScanning(context);
                              }
                            });
                      }
                    });
                  } else if (state is CheckinScanError) {
                    // Prevent showing snackbar if this page is not the top one
                    if (ModalRoute.of(context)?.isCurrent == false) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(state.message),
                        backgroundColor: Colors.red,
                        duration: const Duration(seconds: 3),
                      ),
                    );

                    // Reset scanning after error - same as QR Scanner
                    _resumeScanning(context);
                  }
                },
                builder: (context, checkinState) {
                  // EXACT QR Scanner pattern: Only BlocBuilder inside, NO BlocConsumer
                  return _buildCameraContentWithFaceMonitoring(
                    context,
                    checkinState,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // EXACT QR Scanner pattern: Only BlocBuilder inside (NO BlocConsumer nested!)
  Widget _buildCameraContentWithFaceMonitoring(
    BuildContext context,
    CheckinState checkinState,
  ) {
    return BlocConsumer<FaceRecognitionBloc, FaceRecognitionState>(
      listener: (context, cameraState) {
        // Handle FaceProcessingSuccess by triggering CheckinBloc
        if (cameraState is FaceProcessingSuccess) {
          // Only trigger once by checking if not already processing
          final currentCheckinState = context.read<CheckinBloc>().state;
          if (currentCheckinState is! CheckinProcessing &&
              currentCheckinState is! CheckinFaceSuccess) {
            // Dispatch face recognition event to CheckinBloc
            context.read<CheckinBloc>().add(
              FaceRecognitionCheckinEvent(
                faceEmbedding: cameraState.faceEmbedding,
                eventId: eventId,
              ),
            );
          }
        }

        // Handle FaceProcessingError to show snackbar to user
        // This is UI-level error handling, separate from CheckinBloc business logic
        if (cameraState is FaceProcessingError) {
          // Show error snackbar for immediate user feedback
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(cameraState.message),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );

          // Reset camera state to allow retry
          _resumeScanning(context);
        }
      },
      builder: (context, cameraState) {
        return _buildCameraContent(context, cameraState, checkinState);
      },
    );
  }

  Widget _buildCameraContent(
    BuildContext context,
    FaceRecognitionState cameraState,
    CheckinState checkinState,
  ) {
    return Column(
      children: [
        // Camera Preview Area
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _buildCameraPreview(context, cameraState, checkinState),
            ),
          ),
        ),

        // Instruction text
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Text(
            'Posisikan wajah didalam area',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        // Camera Controls Area - Transparent background like mockup
        Container(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Spacer to center the buttons (no X button)
              const SizedBox(width: 56),

              // Capture Button (now works in both online and offline modes)
              _buildCaptureButton(context, cameraState, checkinState),

              // Flip Camera Button
              BlocBuilder<FaceRecognitionBloc, FaceRecognitionState>(
                builder: (context, state) {
                  return _buildControlButton(
                    icon: Icons.flip_camera_ios,
                    onTap: () {
                      // Toggle camera facing
                      context.read<FaceRecognitionBloc>().add(
                        const ToggleCameraFacingEvent(),
                      );
                    },
                    color: Colors.white,
                    backgroundColor: Colors.grey[600]!,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    required Color backgroundColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }

  Widget _buildCameraPreview(
    BuildContext context,
    FaceRecognitionState cameraState,
    CheckinState checkinState,
  ) {
    if (cameraState is FaceProcessingSuccess) {
      // Display captured image with consistent mirroring
      final isFrontCamera =
          cameraState.lensDirection == CameraLensDirection.front;

      return Stack(
        fit: StackFit.expand,
        children: [
          // Mirror horizontally for front camera (to match preview behavior)
          Transform(
            alignment: Alignment.center,
            transform: isFrontCamera
                ? (Matrix4.identity()..scale(-1.0, 1.0, 1.0))
                : Matrix4.identity(),
            child: Image.file(
              cameraState.capturedImage,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),

          // Dark overlay for readability
          Container(color: Colors.black.withOpacity(0.6)),

          // Loading indicator and text
          const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3,
                ),
                SizedBox(height: 20),
                Text(
                  'Memverifikasi Wajah...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (cameraState is CameraInitialized) {
      // Verify camera controller is actually initialized before rendering
      if (!cameraState.controller.value.isInitialized) {
        return Container(
          color: Colors.black,
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        );
      }

      // Use rebuild key to force recreation of CameraPreview widget
      // This is the same pattern used in QR scanner
      final rebuildKey = cameraState.rebuildKey;

      // Detect if device is tablet (same logic as QR scanner)
      final isTablet =
          MediaQuery.of(context).size.width >= AppBreakpoints.tablet;

      // Check if using front camera
      final isFrontCamera =
          cameraState.lensDirection == CameraLensDirection.front;

      // Detect orientation
      final orientation = MediaQuery.of(context).orientation;
      final isPortrait = orientation == Orientation.portrait;

      // Determine rotation based on device type, orientation, and camera
      int quarterTurns = 0;

      if (isTablet) {
        if (isPortrait) {
          // Portrait Tablet: Use 0 (Standard/Mobile-like)
          // This allows the Camera Plugin to handle the native sensor orientation (90/270) automatically.
          // Using 0 is the most robust way to ensure compatibility with both Emulators (Landscape sensors)
          // and Real Tablets (Portrait sensors) without hardcoding "hacks".
          quarterTurns = 0;
        } else {
          // Landscape Tablet
          // Front: 90 degrees (1 turn)
          // Back: 270 degrees (3 turns)
          quarterTurns = isFrontCamera ? 1 : 3;
        }
      }

      return RotatedBox(
        // Front camera needs 90 deg (1 turn), Back camera needs 270 deg (3 turns)
        quarterTurns: quarterTurns,
        child: Transform(
          alignment: Alignment.center,
          // Mirror horizontally only for front camera on TABLET (not mobile)
          // This makes tablet behavior consistent with mobile (no mirror on mobile)
          transform: (isTablet && isFrontCamera)
              ? (Matrix4.identity()..scale(-1.0, 1.0, 1.0))
              : Matrix4.identity(),
          child: CameraPreview(
            cameraState.controller,
            key: ValueKey('camera_preview_$rebuildKey'),
          ),
        ),
      );
    }

    // Show black screen during initialization
    return Container(
      color: Colors.black,
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }

  Widget _buildCaptureButton(
    BuildContext context,
    FaceRecognitionState cameraState,
    CheckinState checkinState,
  ) {
    final isProcessing = _isProcessing(cameraState, checkinState);
    final canCapture = cameraState is CameraInitialized && !isProcessing;

    return GestureDetector(
      onTap: canCapture
          ? () => context.read<FaceRecognitionBloc>().add(
              const CaptureAndProcessFaceEvent(),
            )
          : null,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: canCapture ? AppColors.primary : Colors.grey,
          shape: BoxShape.circle,
        ),
        child: isProcessing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.camera_alt, color: Colors.white, size: 32),
      ),
    );
  }

  bool _isProcessing(
    FaceRecognitionState cameraState,
    CheckinState checkinState,
  ) {
    return (checkinState is CheckinProcessing && checkinState.type == 'face');
  }
}
