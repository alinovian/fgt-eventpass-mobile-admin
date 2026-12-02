// import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../bloc/checkin_bloc.dart';
import '../bloc/checkin_event.dart';
import '../bloc/checkin_state.dart';
import '../bloc/attendance_stats_bloc.dart';
import '../widgets/success_popup_qr.dart';
import 'face_recognition_page.dart';
import 'participants_list_page.dart';
import 'manual_search_page.dart';
import '../../../../core/widgets/app_status_bar.dart';
import '../../../../core/services/attendance_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/breakpoints.dart';
import '../../../../core/widgets/animated_success_dialog.dart';

/// Page for QR code scanning check-in with camera
class CheckinScannerPage extends StatefulWidget {
  final int eventId;
  final String eventName;

  const CheckinScannerPage({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  @override
  State<CheckinScannerPage> createState() => _CheckinScannerPageState();
}

class _CheckinScannerPageState extends State<CheckinScannerPage> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    // Subscribe to attendance stats only once when page is created
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isInitialized && mounted) {
        context.read<CheckinBloc>().add(
          LoadAttendanceDataEvent(widget.eventId),
        );
        context.read<AttendanceStatsBloc>().add(
          SubscribeToAttendanceStats(widget.eventId),
        );
        _isInitialized = true;
      }
    });
  }

  void _onQRCodeDetected(BuildContext context, BarcodeCapture capture) {
    // Logic blocking sudah dihandle di BLoC layer
    if (capture.barcodes.isNotEmpty) {
      final String? qrCode = capture.barcodes.first.rawValue;
      if (qrCode != null && qrCode.isNotEmpty) {
        // Validate QR code format and scan with eventId
        context.read<CheckinBloc>().add(
          ScanQRCodeEvent(qrCode, widget.eventId),
        );
      }
    }
  }

  void _resumeScanning(BuildContext context) {
    // Reset scanning state in BLoC
    context.read<CheckinBloc>().add(ResetScannerEvent());
  }

  void _navigateToFaceRecognition(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FaceRecognitionPage(
          eventId: widget.eventId,
          eventName: widget.eventName,
        ),
      ),
    );

    // Reinitialize scanner when returning from face recognition
    if (context.mounted) {
      context.read<CheckinBloc>().add(const ReinitializeScannerEvent());
    }
  }

  void _navigateToParticipants(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ParticipantsListPage(
          eventId: widget.eventId,
          eventName: widget.eventName,
        ),
      ),
    );

    // Reset scanner logic when returning
    if (context.mounted) {
      context.read<CheckinBloc>().add(const ResetScannerEvent());
    }
  }

  void _navigateToManualSearch(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ManualSearchPage(
          eventId: widget.eventId,
          eventName: widget.eventName,
        ),
      ),
    );

    // Reset scanner logic when returning
    if (context.mounted) {
      context.read<CheckinBloc>().add(const ResetScannerEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppStatusBar(
      style: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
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
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'QR Code Scanner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      // Flip Camera Button
                      BlocBuilder<CheckinBloc, CheckinState>(
                        builder: (context, state) {
                          final cameraFacing = state is CheckinReady
                              ? state.cameraFacing
                              : CameraFacing.back;

                          return IconButton(
                            icon: Icon(
                              cameraFacing == CameraFacing.back
                                  ? Icons.flip_camera_ios_outlined
                                  : Icons.flip_camera_ios,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              context.read<CheckinBloc>().add(
                                const ToggleCameraEvent(),
                              );
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      // Flash Toggle
                      BlocBuilder<CheckinBloc, CheckinState>(
                        builder: (context, state) {
                          final isFlashOn = state is CheckinInitial
                              ? false
                              : state is CheckinReady
                              ? state.isFlashOn
                              : false;

                          final cameraFacing = state is CheckinReady
                              ? state.cameraFacing
                              : CameraFacing.back;

                          // Flash biasanya tidak tersedia di kamera depan
                          final isFlashAvailable =
                              cameraFacing == CameraFacing.back;

                          return IconButton(
                            icon: Icon(
                              isFlashOn ? Icons.flash_on : Icons.flash_off,
                              color: isFlashAvailable
                                  ? Colors.white
                                  : Colors.grey,
                            ),
                            onPressed: isFlashAvailable
                                ? () {
                                    context.read<CheckinBloc>().add(
                                      const ToggleFlashEvent(),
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

              // Content dengan BlocConsumer
              Expanded(
                child: BlocConsumer<CheckinBloc, CheckinState>(
                  listener: (context, state) {
                    if (state is CheckinScanSuccess) {
                      // Ensure context is still mounted and add small delay
                      Future.microtask(() {
                        if (context.mounted) {
                          Navigator.of(context)
                              .push(
                                HeroDialogRoute(
                                  barrierDismissible: false,
                                  builder: (dialogContext) => SuccessPopupQr(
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
                      // This avoids double snackbar when FaceRecognitionPage is open
                      if (ModalRoute.of(context)?.isCurrent == false) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.red,
                          duration: const Duration(seconds: 3),
                        ),
                      );
                      _resumeScanning(context);
                    }
                  },
                  builder: (context, state) {
                    // Detect if device is tablet
                    final isTablet =
                        MediaQuery.of(context).size.width >=
                        AppBreakpoints.tablet;

                    return Column(
                      children: [
                        // Scanner Area - VERSI BERSIH (TANPA OVERLAY/BORDER)
                        Expanded(
                          flex: 2,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            // ClipRRect tetap ada untuk membuat sudut kamera melengkung (estetik)
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: isTablet
                                  ? Center(
                                      child: AspectRatio(
                                        aspectRatio:
                                            3 / 4, // More standard camera ratio
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              // 1. Mobile Scanner (Kamera Full View)
                                              if (state is CheckinReady ||
                                                  state
                                                      is CheckinAttendanceLoaded)
                                                BlocBuilder<
                                                  CheckinBloc,
                                                  CheckinState
                                                >(
                                                  builder: (context, state) {
                                                    final bloc = context
                                                        .read<CheckinBloc>();
                                                    final controller = bloc
                                                        .getScannerController();

                                                    // Use rebuild key to force recreation
                                                    final rebuildKey =
                                                        state is CheckinReady
                                                        ? state.rebuildKey
                                                        : 0;

                                                    // Detect orientation
                                                    final orientation =
                                                        MediaQuery.of(
                                                          context,
                                                        ).orientation;
                                                    final isPortrait =
                                                        orientation ==
                                                        Orientation.portrait;

                                                    // Determine rotation based on device type and orientation
                                                    // Tablet Portrait: 0 (Standard/Mobile-like)
                                                    // Tablet Landscape: 3 (270 degrees)
                                                    // Mobile: 0
                                                    int quarterTurns = 0;
                                                    if (isTablet) {
                                                      quarterTurns = isPortrait
                                                          ? 0
                                                          : 3;
                                                    }

                                                    return RotatedBox(
                                                      quarterTurns:
                                                          quarterTurns,
                                                      child: MobileScanner(
                                                        key: ValueKey(
                                                          'scanner_$rebuildKey',
                                                        ),
                                                        controller: controller,
                                                        onDetect: (capture) =>
                                                            _onQRCodeDetected(
                                                              context,
                                                              capture,
                                                            ),
                                                        fit: BoxFit
                                                            .cover, // Wajib cover agar memenuhi kotak rounded
                                                        errorBuilder: (context, error) {
                                                          // Handle camera resource conflict gracefully
                                                          // Returns black screen instead of red error screen
                                                          return Container(
                                                            color: Colors.black,
                                                            child: const Center(
                                                              child: CircularProgressIndicator(
                                                                color: AppColors
                                                                    .primary,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                    );
                                                  },
                                                ),

                                              // HAPUS BAGIAN OVERLAY DI SINI

                                              // 2. Loading indicator (Tetap diperlukan saat proses)
                                              if (state is CheckinScanning)
                                                Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.8),
                                                  ),
                                                  child: const Center(
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        CircularProgressIndicator(
                                                          color:
                                                              AppColors.primary,
                                                          strokeWidth: 3,
                                                        ),
                                                        SizedBox(height: 20),
                                                        Text(
                                                          'Memproses QR Code...',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  : Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        // 1. Mobile Scanner (Kamera Full View)
                                        if (state is CheckinReady ||
                                            state is CheckinAttendanceLoaded)
                                          BlocBuilder<
                                            CheckinBloc,
                                            CheckinState
                                          >(
                                            builder: (context, state) {
                                              final bloc = context
                                                  .read<CheckinBloc>();
                                              final controller = bloc
                                                  .getScannerController();

                                              final rebuildKey =
                                                  state is CheckinReady
                                                  ? state.rebuildKey
                                                  : 0;

                                              return MobileScanner(
                                                key: ValueKey(
                                                  'scanner_$rebuildKey',
                                                ),
                                                controller: controller,
                                                onDetect: (capture) =>
                                                    _onQRCodeDetected(
                                                      context,
                                                      capture,
                                                    ),
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error) {
                                                  return Container(
                                                    color: Colors.black,
                                                    child: const Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                            color: AppColors
                                                                .primary,
                                                          ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ),

                                        // 2. Loading indicator
                                        if (state is CheckinScanning)
                                          Container(
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.8,
                                              ),
                                            ),
                                            child: const Center(
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  CircularProgressIndicator(
                                                    color: AppColors.primary,
                                                    strokeWidth: 3,
                                                  ),
                                                  SizedBox(height: 20),
                                                  Text(
                                                    'Memproses QR Code...',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                            ),
                          ),
                        ),

                        // Instruction text
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          child: Text(
                            'Arahkan QR Code',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        // Grouped Container - Counter and Action Buttons
                        Container(
                          margin: EdgeInsets.zero,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(24),
                              topRight: Radius.circular(24),
                              bottomLeft: Radius.circular(0),
                              bottomRight: Radius.circular(0),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Attendance Counter
                                BlocBuilder<
                                  AttendanceStatsBloc,
                                  AttendanceStatsState
                                >(
                                  builder: (context, state) {
                                    int currentCount = state.attendanceCount;
                                    int totalParticipants =
                                        state.totalParticipants;

                                    // Fallback to FutureBuilder only if totalParticipants is 0
                                    if (totalParticipants == 0) {
                                      return FutureBuilder<Map<String, int>>(
                                        future: AttendanceService()
                                            .getAttendanceStats(widget.eventId),
                                        builder: (context, snapshot) {
                                          int total =
                                              snapshot
                                                  .data?['total_participants'] ??
                                              0;
                                          return _buildCounterWidget(
                                            currentCount,
                                            total,
                                          );
                                        },
                                      );
                                    }

                                    // Use data from bloc (works for both online and offline)
                                    return _buildCounterWidget(
                                      currentCount,
                                      totalParticipants,
                                    );
                                  },
                                ),

                                const SizedBox(height: 24),

                                // Action Buttons
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildActionButton(
                                      icon: Icons.people_outline,
                                      label: 'Peserta',
                                      onTap: () =>
                                          _navigateToParticipants(context),
                                    ),
                                    _buildActionButton(
                                      icon: Icons.face,
                                      label: '',
                                      onTap: () =>
                                          _navigateToFaceRecognition(context),
                                      isFace: true,
                                    ),
                                    _buildActionButton(
                                      icon: Icons.search,
                                      label: 'Search',
                                      onTap: () =>
                                          _navigateToManualSearch(context),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                // Bottom text
                                const Text(
                                  'Pilih wajah untuk check-in face recognition',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCounterWidget(int current, int total) {
    return Row(
      children: [
        // Left side - Label and numbers
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'KEHADIRAN REALTIME',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  // letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$current',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      height: 1.0,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      ' / $total peserta',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Right side - Percentage circle
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '${(total > 0) ? ((current / total) * 100).round() : 0}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isFace = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isFace ? 72 : 56,
            height: isFace ? 72 : 56,
            decoration: BoxDecoration(
              color: isFace ? AppColors.primary : Colors.grey[300],
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isFace ? Colors.white : Colors.grey[600],
              size: isFace ? 36 : 28,
            ),
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
