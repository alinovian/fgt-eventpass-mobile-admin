import 'dart:convert';
import 'dart:io';
// import 'dart:typed_data';
import 'dart:ui' as ui;
import '../constants/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:archive/archive.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;
import '../constants/api_constants.dart';
import '../database/database_helper.dart';
import '../services/connectivity_service.dart';

/// Service for QR code generation, download, and sharing
/// Handles both individual and bulk QR code operations with offline support
class QrCodeService {
  // Injected dependencies
  final http.Client _client;
  final SharedPreferences _prefs;
  final DatabaseHelper _databaseHelper;
  final ConnectivityService _connectivityService;

  QrCodeService({
    required http.Client client,
    required SharedPreferences sharedPreferences,
    required DatabaseHelper databaseHelper,
    required ConnectivityService connectivityService,
  }) : _client = client,
       _prefs = sharedPreferences,
       _databaseHelper = databaseHelper,
       _connectivityService = connectivityService;

  /// Get authentication headers with Bearer token
  Future<Map<String, String>> _getHeaders() async {
    final token = _prefs.getString('CACHED_AUTH_TOKEN');
    final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Generate high-quality QR code image with guest name and code label
  /// Uses QrPainter for crisp output with proper text rendering
  Future<Uint8List> generateQrWithLabel({
    required String qrData,
    required String guestName,
    required String qrCode,
    int size = 800, // High resolution for quality output
  }) async {
    // Configure canvas dimensions with padding
    const padding = 60.0;
    const textHeight = 80.0; // Increased text height
    final canvasSize = size.toDouble();
    final qrSize = canvasSize - (padding * 2);
    final totalHeight = canvasSize + textHeight;

    // Create picture recorder
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Fill background with white
    final backgroundPaint = Paint()..color = Colors.white;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, canvasSize, totalHeight),
      backgroundPaint,
    );

    // Create QR painter with higher quality settings
    final qrPainter = QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true, // Remove gaps for better quality
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Colors.black,
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Colors.black,
      ),
      embeddedImageStyle: null,
      embeddedImage: null,
    );

    // Paint QR code on canvas
    canvas.save();
    canvas.translate(padding, padding);
    qrPainter.paint(canvas, Size(qrSize, qrSize));
    canvas.restore();

    // Render text label below QR code
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$guestName - $qrCode',
        style: const TextStyle(
          color: Colors.black,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    textPainter.layout(maxWidth: canvasSize - 40);
    final textOffset = Offset(
      (canvasSize - textPainter.width) / 2,
      canvasSize + 15,
    );
    textPainter.paint(canvas, textOffset);

    // Convert to high-resolution PNG image
    final picture = recorder.endRecording();
    // Use proper resolution for crisp output
    final image = await picture.toImage(
      canvasSize.toInt(),
      totalHeight.toInt(),
    );

    // Convert to bytes with PNG for lossless quality
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Download individual QR code with save or share options
  /// Automatically creates ticket if guest doesn't have one for the event
  Future<void> downloadIndividualQr({
    required BuildContext context,
    required int guestId,
    required String guestName,
    int? activeEventId,
    String? eventName,
    bool showShareDialog = true,
  }) async {
    try {
      // Get guest tickets
      final tickets = await _getGuestTickets(guestId);

      // Select appropriate ticket
      final selectedTicket = _selectTicket(tickets, activeEventId);

      if (selectedTicket == null) {
        if (activeEventId != null) {
          // Offer to create ticket
          if (!context.mounted) return;
          final shouldCreate = await _showCreateTicketDialog(
            context,
            guestName,
          );
          if (shouldCreate) {
            final newTicket = await _createTicketForGuest(
              guestId,
              activeEventId,
            );
            if (newTicket != null) {
              await _processQrDownload(
                context: context,
                ticket: newTicket,
                guestName: guestName,
                showShareDialog: showShareDialog,
                eventName: eventName, // Use eventName for folder structure
              );
            } else {
              throw Exception('Gagal membuat tiket untuk peserta');
            }
          }
        } else {
          // Generate QR with fallback data if no ticket exists
          await _processQrDownloadFallback(
            context: context,
            guestId: guestId,
            guestName: guestName,
            eventName: eventName,
            showShareDialog: showShareDialog,
          );
        }
      } else {
        // Use the existing ticket for QR generation
        await _processQrDownload(
          context: context,
          ticket: selectedTicket,
          guestName: guestName,
          showShareDialog: showShareDialog,
          eventName: eventName, // Use eventName for folder structure
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processQrDownloadFallback({
    required BuildContext context,
    required int guestId,
    required String guestName,
    String? eventName,
    bool showShareDialog = true,
  }) async {
    // Simple fallback QR when no ticket exists
    final qrData = 'GUEST-$guestId';

    final imageBytes = await generateQrWithLabel(
      qrData: qrData,
      guestName: guestName,
      qrCode: qrData,
    );

    if (showShareDialog && context.mounted) {
      await _showShareDialog(context, imageBytes, guestName, qrData, eventName);
    } else {
      await _saveImageToDevice(imageBytes, guestName, qrData, eventName);
    }
  }

  /// Download all QR codes for an event as ZIP archive
  /// Supports both online (API) and offline (database) modes
  Future<void> downloadAllEventQrs({
    required BuildContext context,
    required int eventId,
    required String eventName,
  }) async {
    try {
      // Show confirmation dialog
      if (!context.mounted) return;

      final shouldDownload = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Colors.white,
          title: const Text(
            'Download Semua QR',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Download semua QR Code untuk event "$eventName"?',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7280),
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => {Navigator.of(context).pop(false)},
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Text('Download'),
            ),
          ],
        ),
      );

      if (shouldDownload != true) return;

      // Show loading
      if (!context.mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Check connectivity
      final isConnected = await _connectivityService.isConnected();

      List<_TicketModel> tickets = [];

      if (isConnected) {
        // Online mode: Get all tickets for event from API
        final headers = await _getHeaders();
        final response = await _client.get(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.ticketsEndpoint}?eventID=$eventId',
          ),
          headers: headers,
        );

        if (response.statusCode != 200) {
          throw Exception('Failed to fetch tickets');
        }

        final jsonData = json.decode(response.body);

        if (jsonData is List) {
          // Direct list response
          tickets = jsonData
              .map(
                (item) => _TicketModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
        } else if (jsonData is Map && jsonData['data'] is List) {
          // Wrapped in data property
          tickets = (jsonData['data'] as List)
              .map(
                (item) => _TicketModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
        } else {
          throw Exception('Format respons API tidak sesuai');
        }
      } else {
        // Offline mode: Get all tickets for event from local database
        final db = await _databaseHelper.database;
        final result = await db.query(
          'tickets',
          where: 'eventID = ?',
          whereArgs: [eventId],
        );

        tickets = result.map((data) {
          return _TicketModel(
            id: data['id'] as int? ?? 0,
            eventId: data['eventID'] as int? ?? 0,
            guestId: data['guestID'] as int? ?? 0,
            qrcode: data['qrCode'] as String?,
            guestName: data['fullName'] as String?,
          );
        }).toList();
      }

      if (tickets.isEmpty) {
        throw Exception('Tidak ada peserta untuk event ini');
      }

      // Create ZIP archive
      final archive = Archive();
      int count = 0;

      for (final ticket in tickets) {
        try {
          // Use QR code from backend, fallback to simple format if null
          final qrData = ticket.qrcode ?? 'GUEST-${ticket.guestId}';
          final guestName = ticket.guestName ?? 'Guest-${ticket.guestId}';

          final imageBytes = await generateQrWithLabel(
            qrData: qrData,
            guestName: guestName,
            qrCode: qrData,
          );

          // Format filename: "Nama_Lengkap_-_Kode_QR.png"
          final safeGuestName = guestName
              .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
              .trim()
              .replaceAll(RegExp(r'\s+'), '_');
          final safeQrCode = qrData.replaceAll(RegExp(r'[^a-zA-Z0-9\-]'), '');
          final fileName = '${safeGuestName}_-_$safeQrCode.png';

          final file = ArchiveFile(fileName, imageBytes.length, imageBytes);
          archive.addFile(file);
          count++;
        } catch (e) {
          // Skip invalid tickets
        }
      }

      if (count == 0) {
        throw Exception('Tidak ada QR code yang berhasil dibuat');
      }

      // Encode ZIP
      final zipEncoder = ZipEncoder();
      final zipBytes = zipEncoder.encode(archive);

      if (zipBytes.isEmpty) {
        throw Exception('Gagal membuat file ZIP');
      }

      // Save ZIP file with event name for folder structure
      await _saveZipFile(
        zipBytes: Uint8List.fromList(zipBytes),
        fileName: 'QR_Codes_$eventName.zip',
        eventName: eventName,
      );

      // Close loading and show success
      if (!context.mounted) return;

      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Berhasil mendownload $count QR Code!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Close loading if still open
      if (!context.mounted) return;

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============================================================================
  // Private Helper Methods
  // ============================================================================

  /// Fetch guest tickets from API or local database
  Future<List<_TicketModel>> _getGuestTickets(int guestId) async {
    // Check connectivity
    final isConnected = await _connectivityService.isConnected();

    if (isConnected) {
      // Online mode: fetch from API
      try {
        final headers = await _getHeaders();
        final response = await _client.get(
          Uri.parse('${ApiConstants.baseUrl}${ApiConstants.ticketsEndpoint}'),
          headers: headers,
        );

        if (response.statusCode == 200) {
          final jsonData = json.decode(response.body);

          // Handle different response structures
          List<dynamic> ticketsList;
          if (jsonData is List) {
            ticketsList = jsonData;
          } else if (jsonData is Map && jsonData.containsKey('data')) {
            ticketsList = jsonData['data'] as List? ?? [];
          } else {
            return [];
          }

          final allTickets = ticketsList
              .map((json) {
                try {
                  return _TicketModel.fromJson(json as Map<String, dynamic>);
                } catch (e) {
                  return null;
                }
              })
              .where((ticket) => ticket != null)
              .cast<_TicketModel>()
              .toList();

          final guestTickets = allTickets
              .where((ticket) => ticket.guestId == guestId)
              .toList();

          return guestTickets;
        } else {
          return [];
        }
      } catch (e) {
        return [];
      }
    } else {
      // Offline mode: fetch from local database
      try {
        final db = await _databaseHelper.database;
        final result = await db.query(
          'tickets',
          where: 'guestID = ?',
          whereArgs: [guestId],
        );

        return result.map((data) {
          return _TicketModel(
            id: data['id'] as int? ?? 0,
            eventId: data['eventID'] as int? ?? 0,
            guestId: data['guestID'] as int? ?? 0,
            qrcode: data['qrCode'] as String?,
            guestName: data['fullName'] as String?,
          );
        }).toList();
      } catch (e) {
        debugPrint('Error loading tickets from local database: $e');
        return [];
      }
    }
  }

  /// Select appropriate ticket based on active event or latest ticket
  _TicketModel? _selectTicket(List<_TicketModel> tickets, int? activeEventId) {
    if (tickets.isEmpty) return null;

    // Priority 1: Ticket for active event
    if (activeEventId != null) {
      final activeTicket =
          tickets.where((t) => t.eventId == activeEventId).isNotEmpty
          ? tickets.where((t) => t.eventId == activeEventId).first
          : null;
      if (activeTicket != null) return activeTicket;
    }

    // Priority 2: Latest ticket
    tickets.sort((a, b) => b.id.compareTo(a.id));
    return tickets.first;
  }

  /// Show dialog to confirm ticket creation
  Future<bool> _showCreateTicketDialog(
    BuildContext context,
    String guestName,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text(
              'Buat Tiket',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'Peserta "$guestName" belum memiliki tiket untuk event aktif. Buatkan tiket sekarang?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Buat Tiket'),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// Create a new ticket for guest via API
  Future<_TicketModel?> _createTicketForGuest(int guestId, int eventId) async {
    final headers = await _getHeaders();
    final response = await _client.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.ticketsEndpoint}'),
      headers: headers,
      body: json.encode({
        'eventID': eventId,
        'guestID': guestId,
        'categoryID': 2, // Default regular
      }),
    );

    if (response.statusCode == 201) {
      final jsonData = json.decode(response.body);
      return _TicketModel.fromJson(jsonData['data'] ?? jsonData);
    }
    return null;
  }

  /// Process QR code download with sharing or saving options
  Future<void> _processQrDownload({
    required BuildContext context,
    required _TicketModel ticket,
    required String guestName,
    String? eventName,
    required bool showShareDialog,
  }) async {
    // Use QR code from backend, fallback to simple format if null
    final qrData = ticket.qrcode ?? 'GUEST-${ticket.guestId}';

    final imageBytes = await generateQrWithLabel(
      qrData: qrData,
      guestName: guestName,
      qrCode: qrData,
    );

    if (showShareDialog && context.mounted) {
      await _showShareDialog(context, imageBytes, guestName, qrData, eventName);
    } else {
      await _saveImageToDevice(imageBytes, guestName, qrData, eventName);
    }
  }

  /// Show bottom sheet with save and share options
  Future<void> _showShareDialog(
    BuildContext context,
    Uint8List imageBytes,
    String guestName,
    String qrData,
    String? eventName,
  ) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allow custom height
      backgroundColor: Colors.transparent, // For rounded corners
      builder: (context) => Container(
        margin: const EdgeInsets.only(
          top: 100,
        ), // Ensure it's not covered by device notch
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar for better UX
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Vertical layout for consistent button sizes
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    await _saveImageToDevice(
                      imageBytes,
                      guestName,
                      qrData,
                      eventName,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'QR Code berhasil disimpan ke folder EventPass!',
                          ),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 3),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: ${e.toString()}'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.download, size: 20),
                label: const Text(
                  'Simpan ke Perangkat',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF2563EB), // AppColors.primary
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _shareImage(imageBytes, guestName, qrData, eventName);
                },
                icon: const Icon(Icons.share, size: 20),
                label: const Text(
                  'Bagikan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  foregroundColor: const Color(0xFF2563EB), // AppColors.primary
                  side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            // Safe area padding
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  /// Save QR image to device storage with event-specific folder structure
  Future<void> _saveImageToDevice(
    Uint8List imageBytes,
    String guestName,
    String qrData,
    String? eventName,
  ) async {
    try {
      Directory directory;

      if (Platform.isAndroid) {
        // Check Android version and request permissions
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        final sdkInt = androidInfo.version.sdkInt;

        PermissionStatus permissionStatus;

        if (sdkInt >= 33) {
          // Android 13+ (API 33+) - use media permissions
          permissionStatus = await Permission.photos.request();
        } else if (sdkInt >= 30) {
          // Android 11-12 (API 30-32) - use storage permission
          permissionStatus = await Permission.storage.request();
        } else {
          // Android 10 and below (API 29-) - use legacy storage permission
          permissionStatus = await Permission.storage.request();
        }

        if (permissionStatus.isGranted || permissionStatus.isLimited) {
          // Try to access public Download directory
          try {
            // Get the Downloads directory path
            final downloadsPath = '/storage/emulated/0/Download';
            directory = Directory(downloadsPath);

            // Test if we can write to Downloads directory
            if (await directory.exists()) {
              // Use Downloads directory
            } else {
              throw Exception('Downloads directory not accessible');
            }
          } catch (e) {
            // Fallback to app-specific external directory
            final externalDir = await getExternalStorageDirectory();
            if (externalDir != null) {
              directory = externalDir;
            } else {
              directory = await getApplicationDocumentsDirectory();
            }
          }
        } else {
          // If permission denied, use app-specific directory (doesn't require permission)
          final externalDir = await getExternalStorageDirectory();
          if (externalDir != null) {
            directory = externalDir;
          } else {
            directory = await getApplicationDocumentsDirectory();
          }
        }
      } else {
        // For iOS and other platforms
        directory = await getApplicationDocumentsDirectory();
      }

      // Create EventPass folder inside the chosen directory
      final eventPassDir = Directory(path.join(directory.path, 'EventPass'));
      if (!await eventPassDir.exists()) {
        await eventPassDir.create(recursive: true);
        debugPrint('Created EventPass directory: ${eventPassDir.path}');
      }

      // Create Event-specific subfolder if eventName is provided
      Directory targetDirectory;
      if (eventName != null && eventName.isNotEmpty) {
        // Sanitize event name for folder (remove illegal chars, but keep spaces)
        final safeEventName = eventName
            .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
            .trim();

        targetDirectory = Directory(
          path.join(eventPassDir.path, safeEventName),
        );
        if (!await targetDirectory.exists()) {
          await targetDirectory.create(recursive: true);
          debugPrint(
            'Created event-specific directory: ${targetDirectory.path}',
          );
        }
      } else {
        targetDirectory = eventPassDir;
      }

      directory = targetDirectory;

      // Format filename: "Nama_Lengkap_-_Kode_QR.png"
      final safeGuestName = guestName
          .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');
      final safeQrCode = qrData.replaceAll(RegExp(r'[^a-zA-Z0-9\-]'), '');
      final fileName = '${safeGuestName}_-_$safeQrCode.png';

      final filePath = path.join(directory.path, fileName);
      final file = File(filePath);

      // Write file to storage
      await file.writeAsBytes(imageBytes);

      // Verify file was written successfully
      final fileExists = await file.exists();
      final fileSize = fileExists ? await file.length() : 0;

      if (!fileExists || fileSize == 0) {
        throw Exception('File was not saved properly');
      }

      // File saved successfully
    } catch (e) {
      throw Exception('Gagal menyimpan gambar: ${e.toString()}');
    }
  }

  /// Share QR image via system share sheet
  Future<void> _shareImage(
    Uint8List imageBytes,
    String guestName,
    String qrData,
    String? eventName,
  ) async {
    try {
      final directory = await getTemporaryDirectory();
      // Format filename: "Nama_Lengkap_-_Kode_QR.png"
      final safeGuestName = guestName
          .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');
      final safeQrCode = qrData.replaceAll(RegExp(r'[^a-zA-Z0-9\-]'), '');
      final fileName = '${safeGuestName}_-_$safeQrCode.png';

      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(imageBytes);

      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'QR Code untuk $guestName');
    } catch (e) {
      throw Exception('Gagal membagikan gambar: ${e.toString()}');
    }
  }

  /// Save ZIP file to device storage with event-specific folder
  Future<void> _saveZipFile({
    required Uint8List zipBytes,
    required String fileName,
    String? eventName,
  }) async {
    try {
      Directory directory;

      if (Platform.isAndroid) {
        // Try to use public Downloads directory
        try {
          final downloadsPath = '/storage/emulated/0/Download';
          directory = Directory(downloadsPath);

          if (await directory.exists()) {
            // Use Downloads directory
          } else {
            throw Exception('Downloads directory not accessible');
          }
        } catch (e) {
          // Fallback to app-specific storage
          final externalDir = await getExternalStorageDirectory();
          if (externalDir != null) {
            directory = externalDir;
          } else {
            directory = await getApplicationDocumentsDirectory();
          }
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      // Create EventPass folder
      final eventPassDir = Directory(path.join(directory.path, 'EventPass'));
      if (!await eventPassDir.exists()) {
        await eventPassDir.create(recursive: true);
      }

      // Create event-specific subfolder if provided
      Directory targetDirectory;
      if (eventName != null && eventName.isNotEmpty) {
        // Sanitize event name for folder (remove illegal chars, but keep spaces)
        final safeEventName = eventName
            .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
            .trim();

        targetDirectory = Directory(
          path.join(eventPassDir.path, safeEventName),
        );
        if (!await targetDirectory.exists()) {
          await targetDirectory.create(recursive: true);
        }
      } else {
        targetDirectory = eventPassDir;
      }

      final filePath = path.join(targetDirectory.path, fileName);
      final file = File(filePath);

      await file.writeAsBytes(zipBytes);

      // Verify file was written successfully
      final fileExists = await file.exists();
      final fileSize = fileExists ? await file.length() : 0;

      if (!fileExists || fileSize == 0) {
        throw Exception('ZIP file was not saved properly');
      }
    } catch (e) {
      throw Exception('Gagal menyimpan file: ${e.toString()}');
    }
  }
}

/// Internal ticket model for QR service operations
class _TicketModel {
  final int id;
  final int eventId;
  final int guestId;
  final String? qrcode;
  final String? guestName;

  _TicketModel({
    required this.id,
    required this.eventId,
    required this.guestId,
    this.qrcode,
    this.guestName,
  });

  factory _TicketModel.fromJson(Map<String, dynamic> json) {
    return _TicketModel(
      id: _parseInt(json['id']) ?? 0,
      eventId: _parseInt(json['eventID']) ?? _parseInt(json['eventId']) ?? 0,
      guestId: _parseInt(json['guestID']) ?? _parseInt(json['guestId']) ?? 0,
      qrcode: json['qrcode']?.toString(),
      guestName: json['guestName']?.toString() ?? json['fullName']?.toString(),
    );
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value);
    }
    if (value is double) return value.toInt();
    return null;
  }
}
