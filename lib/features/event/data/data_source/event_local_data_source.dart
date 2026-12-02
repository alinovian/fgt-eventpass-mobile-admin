// ignore_for_file: unused_local_variable
import 'package:flutter/foundation.dart';
import '../../../../core/database/database_helper.dart';
import '../models/event_model.dart';

/// Abstract interface for local event data operations
abstract class EventLocalDataSource {
  Future<List<EventModel>> getLastEvents();
  Future<void> cacheEvents(List<EventModel> events);
  Future<EventModel?> getEventById(int id);
  Future<void> cleanupDeletedEvents(List<int> validEventIds);
  Future<void> deleteEvent(int id);
  Future<void> updatePartialEvent(int id, Map<String, dynamic> values);
}

/// Implementation of EventLocalDataSource using SQLite
/// Handles CRUD operations and cascade deletion for events and related data
class EventLocalDataSourceImpl implements EventLocalDataSource {
  final DatabaseHelper databaseHelper;

  EventLocalDataSourceImpl({required this.databaseHelper});

  /// Caches events to local database using upsert operation
  @override
  Future<void> cacheEvents(List<EventModel> events) async {
    // Ideally we might want to clear old events or just upsert
    // For simplicity, let's upsert
    for (var event in events) {
      await databaseHelper.insertOrUpdate('events', event.toJson());
    }
  }

  /// Retrieves all cached events from local database
  @override
  Future<List<EventModel>> getLastEvents() async {
    final result = await databaseHelper.queryAll('events');
    return result.map((data) => EventModel.fromJson(data)).toList();
  }

  /// Retrieves a specific event by ID from local database
  @override
  Future<EventModel?> getEventById(int id) async {
    final db = await databaseHelper.database;
    final result = await db.query('events', where: 'id = ?', whereArgs: [id]);

    if (result.isNotEmpty) {
      return EventModel.fromJson(result.first);
    }
    return null;
  }

  /// Cleans up deleted events and their associated data (tickets, attendance, guests)
  /// Performs cascade delete to maintain referential integrity
  @override
  // Cleanuporphaned guests (guests that no longer have any tickets) NOT DONE PER EVENT DELETE for simplicity in loop,
  // but let's implement the full cascade for single delete
  @override
  Future<void> deleteEvent(int eventId) async {
    final db = await databaseHelper.database;

    debugPrint('\n===== LOCAL DB: Starting Event Deletion =====');
    debugPrint('LOCAL DB: Event ID: $eventId');

    // 1. Get ticket IDs and guest IDs associated with this event
    final ticketsToDelete = await db.query(
      'tickets',
      columns: ['id', 'guestID'],
      where: 'eventID = ?',
      whereArgs: [eventId],
    );

    debugPrint('LOCAL DB: Found ${ticketsToDelete.length} tickets to delete');

    final Set<int> affectedGuestIds = {};
    final ticketIds = <int>[];

    for (final ticket in ticketsToDelete) {
      ticketIds.add(ticket['id'] as int);
      final guestId = ticket['guestID'] as int?;
      if (guestId != null) {
        affectedGuestIds.add(guestId);
      }
    }

    debugPrint('LOCAL DB: Affected guest IDs: $affectedGuestIds');

    // 2. Delete attendance_queue entries for these tickets
    if (ticketIds.isNotEmpty) {
      // Create '?, ?, ?' string for IN clause
      final placeholders = List.filled(ticketIds.length, '?').join(',');
      final deletedQueue = await db.delete(
        'attendance_queue',
        where: 'ticketID IN ($placeholders)',
        whereArgs: ticketIds,
      );
      debugPrint('LOCAL DB: Deleted $deletedQueue attendance_queue entries');
    }

    // 3. Delete tickets
    final deletedTickets = await db.delete(
      'tickets',
      where: 'eventID = ?',
      whereArgs: [eventId],
    );
    debugPrint('LOCAL DB: Deleted $deletedTickets tickets');

    // 4. Delete the event itself
    final deletedEvents = await db.delete(
      'events',
      where: 'id = ?',
      whereArgs: [eventId],
    );
    debugPrint('LOCAL DB: Deleted $deletedEvents event');

    // 5. Cleanup orphan guests
    int deletedGuests = 0;
    if (affectedGuestIds.isNotEmpty) {
      for (final guestId in affectedGuestIds) {
        // Check if this guest still has any tickets
        final remainingTickets = await db.query(
          'tickets',
          where: 'guestID = ?',
          whereArgs: [guestId],
          limit: 1,
        );

        // If no tickets remain, delete the guest
        if (remainingTickets.isEmpty) {
          await db.delete('guests', where: 'id = ?', whereArgs: [guestId]);
          deletedGuests++;
          debugPrint('LOCAL DB: Deleted orphaned guest ID: $guestId');
        } else {
          debugPrint('LOCAL DB: Guest ID $guestId still has tickets, keeping');
        }
      }
    }

    debugPrint('LOCAL DB: Deleted $deletedGuests orphaned guests');
    debugPrint('===== LOCAL DB: Event Deletion Completed =====\n');
  }

  /// Cleans up deleted events and their associated data (tickets, attendance, guests)
  /// Performs cascade delete to maintain referential integrity
  @override
  Future<void> cleanupDeletedEvents(List<int> validEventIds) async {
    final db = await databaseHelper.database;

    // Get all local events
    final localEvents = await getLastEvents();
    final localEventIds = localEvents.map((e) => e.id).toList();

    // Find events that are in local but not in server (deleted events)
    final deletedEventIds = localEventIds
        .where((localId) => !validEventIds.contains(localId))
        .toList();

    if (deletedEventIds.isEmpty) {
      return;
    }

    // Use our new single delete method
    for (final eventId in deletedEventIds) {
      await deleteEvent(eventId);
    }
  }

  @override
  Future<void> updatePartialEvent(int id, Map<String, dynamic> values) async {
    final db = await databaseHelper.database;
    await db.update('events', values, where: 'id = ?', whereArgs: [id]);
  }
}
