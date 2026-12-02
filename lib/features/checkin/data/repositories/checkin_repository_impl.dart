import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../domain/entities/guest_ticket.dart';
import '../../domain/entities/scan_result.dart';
import '../../domain/entities/attendance_log.dart';
import '../../domain/repositories/checkin_repository.dart';
import '../data_source/checkin_local_data_source.dart';
import '../data_source/checkin_remote_data_source.dart';
import '../data_source/attendance_firebase_data_source.dart';
import '../../../event/domain/repositories/event_repository.dart';

/// Repository implementation coordinating online/offline check-in logic
class CheckinRepositoryImpl implements CheckinRepository {
  final CheckinRemoteDataSource remoteDataSource;
  final CheckinLocalDataSource localDataSource;
  final AttendanceFirebaseDataSource firebaseDataSource;
  final EventRepository eventRepository;
  final SharedPreferences sharedPreferences;
  final ConnectivityService connectivityService;

  static const String cachedTokenKey = 'CACHED_AUTH_TOKEN';

  CheckinRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.firebaseDataSource,
    required this.eventRepository,
    required this.sharedPreferences,
    required this.connectivityService,
  });

  Future<bool> get isConnected async => await connectivityService.isConnected();

  Future<String> _getEventName(int eventId) async {
    try {
      final result = await eventRepository.getEventById(eventId);
      return result.fold((failure) => 'Unknown Event', (event) => event.name);
    } catch (e) {
      return 'Unknown Event';
    }
  }

  String _getToken() {
    return sharedPreferences.getString(cachedTokenKey) ?? '';
  }

  @override
  Future<ScanResult> scanQRCode(String qrCode, int eventId) async {
    if (await isConnected) {
      // Remote Check-in
      try {
        final result = await remoteDataSource.scanQRCode(
          qrCode,
          eventId,
          _getToken(),
        );

        if (result.success && result.guest != null) {
          final eventName = await _getEventName(eventId);
          await firebaseDataSource.logAttendance(eventId, {
            'guestId': result.guest!.guestId,
            'guestName': result.guest!.fullName,
            'method': 'qr',
          }, eventName: eventName);

          // Update local database immediately
          await localDataSource.updateTicketStatus(
            result.guest!.id,
            'hadir',
            result.attendanceLog?.scannedTime ??
                DateTime.now().toIso8601String(),
          );
        }

        return ScanResult(
          success: result.success,
          message: result.message,
          guest: result.guest,
          attendanceLog: result.attendanceLog,
        );
      } catch (e) {
        // If remote fails but connected, return failure? or try local?
        // Usually if connected we trust remote.
        return ScanResult(success: false, message: e.toString());
      }
    } else {
      // Offline Check-in validation
      try {
        final ticket = await localDataSource.validateTicketOffline(qrCode);
        if (ticket != null) {
          // Valid ticket found locally
          // Check if it belongs to this event? (Ticket table has eventID)
          if (ticket.eventId != eventId) {
            return ScanResult(
              success: false,
              message: "QR Code tidak terdaftar untuk event ini",
            );
          }

          // Check if guest is validated (not pending)
          if (ticket.status.toLowerCase() == 'pending') {
            return ScanResult(
              success: false,
              message: "Peserta belum divalidasi (Status: Pending)",
            );
          }

          // Check if already checked in
          if (ticket.status.toLowerCase() == 'hadir') {
            return ScanResult(
              success: false,
              message: "Peserta sudah check-in sebelumnya",
            );
          }

          // Local validation might need to check if we already scanned this in queue.
          // For now, simplicity: Record it.

          final now = DateTime.now();
          await localDataSource.saveOfflineCheckin(
            ticket.id,
            now.toIso8601String(),
          );

          final log = AttendanceLog(
            id: 0, // Temp ID
            eventGuestId: ticket.id,
            scannedTime: '${now.hour}:${now.minute}:${now.second}',
            createdAt: now,
          );

          return ScanResult(
            success: true,
            message: "Offline: Check-in berhasil (Akan disinkronisasi)",
            guest: ticket, // Pass the ticket directly
            attendanceLog: log,
          );
        } else {
          return ScanResult(
            success: false,
            message: "Offline: QR Code tidak valid atau belum disinkronisasi",
          );
        }
      } catch (e) {
        return ScanResult(success: false, message: "Offline Error: $e");
      }
    }
  }

  @override
  Future<ScanResult> manualCheckin(
    String guestName,
    int eventId, {
    int? guestId,
  }) async {
    // Manual checkin implies searching by name.
    // Offline: Search local tickets by name?
    // User requirement: "fitur guest... hanya ada fitur get...".
    // Manual checkin usually uses Guest Name.

    if (await isConnected) {
      final result = await remoteDataSource.manualCheckin(
        guestName,
        eventId,
        _getToken(),
        guestId: guestId,
      );

      if (result.success && result.guest != null) {
        final eventName = await _getEventName(eventId);
        await firebaseDataSource.logAttendance(eventId, {
          'guestId': result.guest!.guestId,
          'guestName': result.guest!.fullName,
          'method': 'manual',
        }, eventName: eventName);

        // Update local database immediately
        await localDataSource.updateTicketStatus(
          result.guest!.id,
          'hadir',
          result.attendanceLog?.scannedTime ?? DateTime.now().toIso8601String(),
        );
      }

      return ScanResult(
        success: result.success,
        message: result.message,
        guest: result.guest,
        attendanceLog: result.attendanceLog,
      );
    } else {
      // Offline manual check-in
      try {
        // Search for the guest in local database
        final tickets = await localDataSource.getLocalTickets(
          eventId,
          query: guestName,
        );

        // Find exact match
        GuestTicket? matchedTicket;
        for (var ticket in tickets) {
          if (ticket.fullName.toLowerCase() == guestName.toLowerCase()) {
            matchedTicket = ticket;
            break;
          }
        }

        if (matchedTicket == null) {
          return ScanResult(
            success: false,
            message: "Offline: Peserta tidak ditemukan",
          );
        }

        // Check if validated
        if (matchedTicket.status.toLowerCase() == 'pending') {
          return ScanResult(
            success: false,
            message: "Offline: Peserta belum divalidasi (Status: Pending)",
          );
        }

        // Check if already checked in
        if (matchedTicket.status.toLowerCase() == 'hadir') {
          return ScanResult(
            success: false,
            message: "Offline: Peserta sudah check-in sebelumnya",
          );
        }

        // Save to offline queue
        final now = DateTime.now();
        await localDataSource.saveOfflineManualCheckin(
          guestName,
          eventId,
          now.toIso8601String(),
        );

        final log = AttendanceLog(
          id: 0,
          eventGuestId: matchedTicket.id,
          scannedTime: '${now.hour}:${now.minute}:${now.second}',
          createdAt: now,
        );

        return ScanResult(
          success: true,
          message: "Offline: Check-in berhasil (Akan disinkronisasi)",
          guest: matchedTicket,
          attendanceLog: log,
        );
      } catch (e) {
        return ScanResult(success: false, message: "Offline Error: $e");
      }
    }
  }

  @override
  Future<ScanResult> faceRecognitionCheckin(
    String faceEmbedding,
    int eventId,
  ) async {
    if (await isConnected) {
      // Online mode - call API
      try {
        final result = await remoteDataSource.faceRecognitionCheckin(
          faceEmbedding,
          eventId,
          _getToken(),
        );

        // Log to Firebase if successful
        if (result.success && result.guest != null) {
          final eventName = await _getEventName(eventId);
          await firebaseDataSource.logAttendance(eventId, {
            'guestId': result.guest!.guestId,
            'guestName': result.guest!.fullName,
            'method': 'face',
          }, eventName: eventName);

          // Update local database immediately
          await localDataSource.updateTicketStatus(
            result.guest!.id,
            'hadir',
            result.attendanceLog?.scannedTime ??
                DateTime.now().toIso8601String(),
          );
        }

        return ScanResult(
          success: result.success,
          message: result.message,
          guest: result.guest,
          attendanceLog: result.attendanceLog,
        );
      } catch (e) {
        return ScanResult(
          success: false,
          message: 'Gagal melakukan check-in: $e',
        );
      }
    } else {
      // Offline mode - save to local queue
      try {
        final now = DateTime.now();
        final scannedTime = now.toIso8601String();

        // Save to offline queue and get the matched ticket ID
        final matchedTicketID = await localDataSource.saveOfflineFaceCheckin(
          faceEmbedding,
          eventId,
          scannedTime,
        );

        // Get complete ticket info from local database using the matched ticket ID
        final ticket = await localDataSource.getTicketById(matchedTicketID);

        if (ticket != null) {
          if (ticket.status.toLowerCase() == 'pending') {
            return ScanResult(
              success: false,
              message: 'Check-in Gagal: Peserta belum divalidasi (Pending)',
            );
          }

          return ScanResult(
            success: true,
            message: 'Check-in berhasil (offline)',
            guest: GuestTicket(
              id: ticket.id,
              eventId: ticket.eventId,
              guestId: ticket.guestId,
              categoryId: ticket.categoryId,
              fullName: ticket.fullName,
              email: ticket.email,
              affiliation: ticket.affiliation,
              category: ticket.category,
              status: 'hadir',
              qrCode: ticket.qrCode,
            ),
          );
        }

        return ScanResult(
          success: true,
          message: 'Check-in berhasil (offline)',
        );
      } catch (e) {
        return ScanResult(success: false, message: e.toString());
      }
    }
  }

  @override
  Future<List<GuestTicket>> searchParticipants(
    int eventId, {
    String? query,
  }) async {
    if (await isConnected) {
      try {
        final results = await remoteDataSource.searchParticipants(
          eventId,
          _getToken(),
          query: query,
        );

        // Convert to entities and filter out pending
        final tickets = results
            .where((model) => model.status.toLowerCase() != 'pending')
            .map(
              (model) => GuestTicket(
                id: model.id,
                eventId: model.eventId,
                guestId: model.guestId,
                categoryId: model.categoryId,
                fullName: model.fullName,
                email: model.email,
                affiliation: model.affiliation,
                category: model.category,
                status: model.status,
                qrCode: model.qrCode,
                faceEmbedding: model.faceEmbedding,
              ),
            )
            .toList();

        // Cache tickets (essential for offline scanning)
        // Only cache if no query (complete list), or maybe always cache?
        // Better to cache when fetching all.
        if (query == null || query.isEmpty) {
          await localDataSource.cacheTickets(results);
        }

        return tickets;
      } catch (e) {
        // Fallback?
        return [];
      }
    } else {
      // Offline search/list from local database
      try {
        final results = await localDataSource.getLocalTickets(
          eventId,
          query: query,
        );

        // Convert to entities and filter out pending
        return results
            .where((model) => model.status.toLowerCase() != 'pending')
            .map(
              (model) => GuestTicket(
                id: model.id,
                eventId: model.eventId,
                guestId: model.guestId,
                categoryId: model.categoryId,
                fullName: model.fullName,
                email: model.email,
                affiliation: model.affiliation,
                category: model.category,
                status: model.status,
                qrCode: model.qrCode,
                faceEmbedding: model.faceEmbedding,
              ),
            )
            .toList();
      } catch (e) {
        return [];
      }
    }
  }

  @override
  Future<List<GuestTicket>> getEventParticipants(int eventId) async {
    return searchParticipants(eventId);
  }

  @override
  Stream<int> getAttendanceCountStream(int eventId) {
    if (connectivityService.isConnected == true) {
      // Use method properly if possible, but stream is stream.
      return firebaseDataSource.getAttendanceCountStream(eventId);
    }
    // Offline stream?
    // Maybe just return empty or Stream.value(0).
    // Or logic to sum local logs + last known?
    // For now stick to Firebase, meaning 0 or error when offline.
    return firebaseDataSource.getAttendanceCountStream(eventId);
  }

  @override
  Future<void> syncOfflineCheckins() async {
    if (!await isConnected) return; // Cannot sync if offline

    try {
      final pendingCheckins = await localDataSource.getPendingCheckins();

      for (var checkin in pendingCheckins) {
        final ticketId = checkin['ticketID'] as int;
        final id = checkin['id'] as int;
        final method =
            checkin['method'] as String? ?? 'qr'; // Default to qr if null
        final scannedTime =
            checkin['scannedTime'] as String?; // Get offline scanned time

        // Get Ticket details
        final ticket = await localDataSource.getTicketById(ticketId);
        if (ticket != null) {
          try {
            ScanResult result;

            // Use the correct method based on how it was checked in offline
            if (method == 'manual' || method == 'face') {
              // Sync as manual check-in (face recognition also uses manual endpoint)
              result = await remoteDataSource.manualCheckin(
                ticket.fullName,
                ticket.eventId,
                _getToken(),
                scannedTime: scannedTime, // Send offline scanned time
              );

              // Log to Firebase with correct method and offline time
              if (result.success && result.guest != null) {
                final eventName = await _getEventName(ticket.eventId);
                await firebaseDataSource.logAttendance(
                  ticket.eventId,
                  {
                    'guestId': result.guest!.guestId,
                    'guestName': result.guest!.fullName,
                    'method': method, // Use original method (manual or face)
                  },
                  eventName: eventName,
                  timestamp: scannedTime, // Use offline scanned time
                );
              }
            } else {
              // Sync as QR check-in (default)
              result = await remoteDataSource.scanQRCode(
                ticket.qrCode,
                ticket.eventId,
                _getToken(),
                scannedTime: scannedTime, // Send offline scanned time
              );

              // Log to Firebase with correct method and offline time
              if (result.success && result.guest != null) {
                final eventName = await _getEventName(ticket.eventId);
                await firebaseDataSource.logAttendance(
                  ticket.eventId,
                  {
                    'guestId': result.guest!.guestId,
                    'guestName': result.guest!.fullName,
                    'method': 'qr',
                  },
                  eventName: eventName,
                  timestamp: scannedTime, // Use offline scanned time
                );
              }
            }

            if (result.success) {
              await localDataSource.markCheckinSynced(id);
            } else {
              // If failed because already checked in, also mark as synced
              // to prevent infinite loop of errors
              if (result.message.toLowerCase().contains('sudah check-in') ||
                  result.message.toLowerCase().contains('already') ||
                  result.message.toLowerCase().contains('hadir')) {
                // FORCE LOG to Firebase even if backend says duplicate
                // This ensures offline check-ins (which might be the first time seeing this)
                // get recorded in report if they were missing.
                try {
                  final eventName = await _getEventName(ticket.eventId);
                  await firebaseDataSource.logAttendance(
                    ticket.eventId,
                    {
                      'guestId': ticket.guestId,
                      'guestName': ticket.fullName,
                      'method': method,
                    },
                    eventName: eventName,
                    timestamp: scannedTime,
                  );
                } catch (e) {
                  // Ignore firebase errors safely
                }

                await localDataSource.markCheckinSynced(id);
              }
              // Keep in queue to retry later if it's a real error (e.g. server error)
            }
          } catch (e) {
            // Keep in queue to retry later
          }
        } else {
          // Ticket not found? Maybe delete this queue item as it's invalid.
          await localDataSource.markCheckinSynced(id);
        }
      }
    } catch (e) {
      // Sync failed
    }
  }
}
