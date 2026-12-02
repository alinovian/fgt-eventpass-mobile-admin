import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../domain/entities/event.dart';
import '../../domain/repositories/event_repository.dart';
import '../data_source/event_local_data_source.dart';
import '../data_source/event_remote_data_source.dart';
import '../models/event_model.dart';
import '../../../checkin/data/data_source/attendance_firebase_data_source.dart';

/// Implementation of EventRepository with online/offline sync strategy
/// Prioritizes remote data when online, falls back to cache when offline
class EventRepositoryImpl implements EventRepository {
  final EventRemoteDataSource remoteDataSource;
  final EventLocalDataSource localDataSource;
  final ConnectivityService connectivityService;
  final AttendanceFirebaseDataSource attendanceFirebaseDataSource;

  EventRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.connectivityService,
    required this.attendanceFirebaseDataSource,
  });

  Future<bool> get isConnected async => await connectivityService.isConnected();

  @override
  Future<Either<Exception, List<Event>>> getEvents() async {
    // Strategy:
    // If Online: Fetch Remote -> Cache Local -> Return Remote (or Local if remote fails?)
    // If Offline: Return Local
    try {
      if (await isConnected) {
        try {
          final List<EventModel> events = await remoteDataSource.getEvents();

          // Cache events from server
          await localDataSource.cacheEvents(events);

          // Cleanup events that were deleted from server
          final validEventIds = events.map((e) => e.id).toList();
          await localDataSource.cleanupDeletedEvents(validEventIds);

          return Right(events);
        } catch (e) {
          // If remote fails but we have connectivity (e.g. server error), try local?
          // Or just return error. Let's return error to act normal,
          // but maybe we should fallback. For now, strict sync.
          // Wait, user wants "sync automatically". If server is down, local might be stale.
          // Let's fallback to local if remote fails even if connected?
          // No, existing behavior is to return error. I should probably stick to that unless offline.
          return Left(Exception(e.toString()));
        }
      } else {
        // Offline
        final localEvents = await localDataSource.getLastEvents();
        return Right(localEvents);
      }
    } on Exception catch (e) {
      return Left(e);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, Event>> getEventById(int id) async {
    try {
      if (await isConnected) {
        final EventModel event = await remoteDataSource.getEventById(id);
        // We might want to cache individual event fetch too?
        // But getEvents caches all.
        return Right(event);
      } else {
        final localEvent = await localDataSource.getEventById(id);
        if (localEvent != null) {
          return Right(localEvent);
        } else {
          return Left(Exception("Event not found locally"));
        }
      }
    } on Exception catch (e) {
      return Left(e);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, Event>> createEvent({
    required String name,
    required String description,
    required String location,
    required String date,
    required String time,
    required String token,
    required int userID,
  }) async {
    if (!await isConnected) {
      return Left(Exception("Fitur ini tidak tersedia dalam mode offline"));
    }
    try {
      final EventModel event = await remoteDataSource.createEvent(
        name: name,
        description: description,
        location: location,
        date: date,
        time: time,
        token: token,
        userID: userID,
      );
      // Cache the new event locally
      await localDataSource.cacheEvents([event]);
      return Right(event);
    } on Exception catch (e) {
      return Left(e);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, void>> updateEvent(
    int id,
    Map<String, dynamic> data,
  ) async {
    if (!await isConnected) {
      return Left(Exception("Fitur ini tidak tersedia dalam mode offline"));
    }
    try {
      await remoteDataSource.updateEvent(id, data);
      await localDataSource.updatePartialEvent(id, data);
      return const Right(null);
    } on Exception catch (e) {
      return Left(e);
    } catch (e) {
      return Left(Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, void>> deleteEvent(int id) async {
    if (!await isConnected) {
      return Left(Exception("Fitur ini tidak tersedia dalam mode offline"));
    }
    try {
      debugPrint('===== STARTING EVENT DELETION =====');
      debugPrint('Event ID to delete: $id');

      // Step 1: Delete event from remote API (this also deletes guests on backend)
      debugPrint('Step 1: Deleting event from API (including guests)...');
      await remoteDataSource.deleteEvent(id);
      debugPrint('Step 1: Event deleted from API successfully');

      // Step 2: Delete all attendance logs for this event from Firebase
      debugPrint('Step 2: Deleting attendance logs from Firebase...');
      await attendanceFirebaseDataSource.deleteEventLogs(id);
      debugPrint('Step 2: Attendance logs deletion completed');

      // Step 3: Cleanup local database (cascade delete event, tickets, and orphaned guests)
      debugPrint('Step 3: Cleaning up local database...');
      await localDataSource.deleteEvent(id);
      debugPrint('Step 3: Local database cleanup completed');

      debugPrint('===== EVENT DELETION COMPLETED =====');
      return const Right(null);
    } on Exception catch (e) {
      debugPrint('ERROR in deleteEvent: $e');
      return Left(e);
    } catch (e) {
      debugPrint('ERROR in deleteEvent: $e');
      return Left(Exception(e.toString()));
    }
  }
}
