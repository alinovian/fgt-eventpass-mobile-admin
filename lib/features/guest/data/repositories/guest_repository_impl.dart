import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../domain/entities/guest.dart';
import '../../domain/repositories/guest_repository.dart';
import '../data_source/guest_local_data_source.dart';
import '../data_source/guest_remote_data_source.dart';
import '../models/guest_model.dart';
import '../../../checkin/data/data_source/attendance_firebase_data_source.dart';

/// Implementation of GuestRepository with online/offline sync strategy
/// Prioritizes remote data when online, falls back to cache when offline
class GuestRepositoryImpl implements GuestRepository {
  final GuestRemoteDataSource remoteDataSource;
  final GuestLocalDataSource localDataSource;
  final ConnectivityService connectivityService;
  final AttendanceFirebaseDataSource attendanceFirebaseDataSource;

  GuestRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.connectivityService,
    required this.attendanceFirebaseDataSource,
  });

  Future<bool> get isConnected async => await connectivityService.isConnected();

  @override
  Future<Either<Exception, List<Guest>>> getAllGuests() async {
    try {
      if (await isConnected) {
        try {
          final guestModels = await remoteDataSource.getGuests();
          return Right(guestModels);
        } catch (e) {
          return Left(Exception('Failed to get guests: $e'));
        }
      } else {
        final localGuests = await localDataSource.getLastGuests();
        return Right(localGuests);
      }
    } catch (e) {
      return Left(Exception('Failed to get guests: $e'));
    }
  }

  @override
  Future<Either<Exception, List<Guest>>> getGuestsByUserId(int userId) async {
    try {
      if (await isConnected) {
        final guestModels = await remoteDataSource.getGuestsByUserId(userId);
        // Data not cached here to strictly follow "only cache event participants" rule
        // await localDataSource.cacheGuests(guestModels);
        return Right(guestModels);
      } else {
        // Filter local guests by userID
        final allGuests = await localDataSource.getLastGuests();
        final filtered = allGuests.where((g) => g.userID == userId).toList();
        return Right(filtered);
      }
    } catch (e) {
      return Left(Exception('Failed to get guests by user ID: $e'));
    }
  }

  @override
  Future<Either<Exception, List<Guest>>> getEventParticipants(
    int eventId,
  ) async {
    // This is essentially getting tickets/participants.
    // Remote returns GuestModel but it's actually ticket info in disguise usually?
    // Based on GuestTicketModel existing, maybe this is different.
    // The GuestModel.fromJson handles "event participants".

    // For now, simple pass-through if online.
    try {
      if (await isConnected) {
        final guestModels = await remoteDataSource.getEventParticipants(
          eventId,
        );
        // CACHE the participants (tickets) so offline mode works!
        await localDataSource.cacheEventParticipants(eventId, guestModels);
        // CACHE guests details into guests table for offline usage/face recognition
        await localDataSource.cacheGuests(guestModels);
        return Right(guestModels);
      }
      return Right(await localDataSource.getEventParticipants(eventId));
    } catch (e) {
      return Left(Exception('Failed to get event participants: $e'));
    }
  }

  @override
  Future<Either<Exception, Guest>> getGuestById(int id) async {
    try {
      if (await isConnected) {
        final guestModel = await remoteDataSource.getGuestById(id);
        return Right(guestModel);
      } else {
        // Try to find in local
        final allGuests = await localDataSource.getLastGuests();
        try {
          final guest = allGuests.firstWhere((g) => g.id == id);
          return Right(guest);
        } catch (e) {
          return Left(Exception("Guest not found locally"));
        }
      }
    } catch (e) {
      return Left(Exception('Failed to get guest by ID: $e'));
    }
  }

  @override
  Future<Either<Exception, Guest>> createGuest(
    Guest guest, {
    File? photo,
  }) async {
    if (!await isConnected) {
      return Left(Exception('Fitur ini tidak tersedia dalam mode offline'));
    }
    try {
      final guestModel = GuestModel(
        id: guest.id,
        userID: guest.userID,
        fullName: guest.fullName,
        affiliation: guest.affiliation,
        email: guest.email,
        phone: guest.phone,
        faceEmbedding: guest.faceEmbedding,
        photoUrl: guest.photoUrl,
        category: guest.category,
      );

      final createdGuest = await remoteDataSource.createGuest(
        guestModel,
        photo: photo,
      );
      // Cache the new guest locally
      await localDataSource.addGuest(createdGuest);

      return Right(createdGuest);
    } catch (e) {
      return Left(Exception('Failed to create guest: $e'));
    }
  }

  @override
  Future<Either<Exception, Guest>> updateGuest(
    Guest guest, {
    File? photo,
  }) async {
    if (!await isConnected) {
      return Left(Exception('Fitur ini tidak tersedia dalam mode offline'));
    }
    try {
      final guestModel = GuestModel(
        id: guest.id,
        userID: guest.userID,
        fullName: guest.fullName,
        affiliation: guest.affiliation,
        email: guest.email,
        phone: guest.phone,
        faceEmbedding: guest.faceEmbedding,
        photoUrl: guest.photoUrl,
        category: guest.category,
      );

      final updatedGuest = await remoteDataSource.updateGuest(
        guestModel,
        photo: photo,
      );
      // Update the guest locally
      await localDataSource.addGuest(updatedGuest);

      return Right(updatedGuest);
    } catch (e) {
      if (e.toString().startsWith('Exception: ')) {
        return Left(Exception(e.toString().replaceFirst('Exception: ', '')));
      }
      return Left(Exception('$e'));
    }
  }

  @override
  Future<Either<Exception, void>> deleteGuest(int id) async {
    if (!await isConnected) {
      return Left(Exception('Fitur ini tidak tersedia dalam mode offline'));
    }
    try {
      debugPrint('===== STARTING GUEST DELETION =====');
      debugPrint('Guest ID to delete: $id');

      // Delete guest from remote API
      debugPrint('Step 1: Deleting guest from API...');
      await remoteDataSource.deleteGuest(id);
      debugPrint('Step 1: Guest deleted from API successfully');

      // Delete all attendance logs for this guest from Firebase
      debugPrint('Step 2: Deleting attendance logs from Firebase...');
      await attendanceFirebaseDataSource.deleteGuestLogs(id);
      debugPrint('Step 2: Attendance logs deletion completed');

      // Update local database immediately
      await localDataSource.deleteGuest(id);

      debugPrint('===== GUEST DELETION COMPLETED =====');
      return const Right(null);
    } catch (e) {
      debugPrint('ERROR in deleteGuest: $e');
      return Left(Exception('Failed to delete guest: $e'));
    }
  }

  @override
  Future<Either<Exception, String>> createEventGuest({
    required int eventId,
    required int guestId,
    required int categoryId,
  }) async {
    try {
      if (await isConnected) {
        final qrCode = await remoteDataSource.createEventGuest(
          eventId: eventId,
          guestId: guestId,
          categoryId: categoryId,
        );
        return Right(qrCode);
      } else {
        // Offline Creation!
        final qrCode = await localDataSource.createEventGuest(
          eventId: eventId,
          guestId: guestId,
          categoryId: categoryId,
        );
        return Right(qrCode);
      }
    } catch (e) {
      return Left(Exception('Failed to create event guest relation: $e'));
    }
  }

  /// Sinkronisasi guest hanya untuk peserta event tertentu (cache efisien)
  Future<Either<Exception, void>> syncEventGuests(int eventId) async {
    try {
      if (await isConnected) {
        // Ambil semua guest dari server
        final allGuests = await remoteDataSource.getGuests();
        // Ambil peserta event (dari server)
        final eventParticipants = await remoteDataSource.getEventParticipants(
          eventId,
        );
        final allowedGuestIds = eventParticipants.map((e) => e.id).toList();
        // Cache hanya guest yang menjadi peserta event
        await localDataSource.cacheGuests(
          allGuests,
          allowedGuestIds: allowedGuestIds,
        );
        // Cache juga tickets (agar offline tetap bisa)
        await localDataSource.cacheEventParticipants(
          eventId,
          eventParticipants,
        );
        return const Right(null);
      } else {
        // Offline: tidak perlu sync
        return const Right(null);
      }
    } catch (e) {
      return Left(Exception('Failed to sync event guests: $e'));
    }
  }

  @override
  Future<Either<Exception, List<Guest>>> getPendingGuests(int eventId) async {
    if (!await isConnected) {
      return Left(Exception('Fitur ini tidak tersedia dalam mode offline'));
    }
    try {
      final guests = await remoteDataSource.getPendingGuests(eventId);
      return Right(guests);
    } catch (e) {
      return Left(Exception('Failed to get pending guests: $e'));
    }
  }

  @override
  Future<Either<Exception, void>> validateGuest(
    int ticketId,
    String action, {
    int? categoryId,
  }) async {
    if (!await isConnected) {
      return Left(Exception('Fitur ini tidak tersedia dalam mode offline'));
    }
    try {
      await remoteDataSource.validateGuest(
        ticketId,
        action,
        categoryId: categoryId,
      );
      return const Right(null);
    } catch (e) {
      return Left(Exception('Failed to validate guest: $e'));
    }
  }
}
