// ignore_for_file: unused_local_variable

import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/services/face_recognition_service.dart';
import '../models/guest_ticket_model.dart';

/// Local data source for offline check-in operations using SQLite
class CheckinLocalDataSource {
  final DatabaseHelper databaseHelper;

  CheckinLocalDataSource({required this.databaseHelper});

  // Method to cache tickets (Run this when online to update local DB)
  Future<void> cacheTickets(List<GuestTicketModel> tickets) async {
    final db = await databaseHelper.database;
    final batch = db.batch();

    for (var ticket in tickets) {
      // 1. Cache Ticket (Convert to JSON and remove faceEmbedding as tickets table doesn't have it)
      final ticketData = ticket.toJson();
      ticketData.remove('faceEmbedding');
      ticketData.remove('userID');
      ticketData.remove('phone');
      ticketData.remove('photoUrl');
      // scannedAt is already in toJson(), so it will be inserted to tickets table

      batch.insert(
        'tickets',
        ticketData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // 2. Cache Guest Data (especially faceEmbedding)
      // We upsert into guests table to ensure JOIN works
      batch.insert('guests', {
        'id': ticket.guestId,
        'userID': ticket.userId,
        'fullName': ticket.fullName,
        'email': ticket.email,
        'affiliation': ticket.affiliation,
        'category': ticket.category,
        'faceEmbedding': ticket.faceEmbedding,
        'photoUrl': ticket.photoUrl,
        'phone': ticket.phone,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    await batch.commit(noResult: true);
  }

  // Method to validate QR offline
  Future<GuestTicketModel?> validateTicketOffline(String qrCode) async {
    final db = await databaseHelper.database;
    final result = await db.query(
      'tickets',
      where: 'qrCode = ?',
      whereArgs: [qrCode],
    );

    if (result.isNotEmpty) {
      return GuestTicketModel.fromJson(result.first);
    }
    return null;
  }

  Future<GuestTicketModel?> getTicketById(int id) async {
    final db = await databaseHelper.database;
    final result = await db.query('tickets', where: 'id = ?', whereArgs: [id]);

    if (result.isNotEmpty) {
      return GuestTicketModel.fromJson(result.first);
    }
    return null;
  }

  // Save check-in to queue (for offline mode)
  Future<void> saveOfflineCheckin(int ticketID, String scannedTime) async {
    final db = await databaseHelper.database;
    await db.insert('attendance_queue', {
      'ticketID': ticketID,
      'scannedTime': scannedTime,
      'method': 'qr',
      'isSynced': 0,
    });

    // Also update ticket status locally to reflect "hadir" immediately in UI if we were to query it
    // But currently UI might just rely on the success message.
    // Option: Update ticket status in local DB
    await db.update(
      'tickets',
      {'status': 'hadir'},
      where: 'id = ?',
      whereArgs: [ticketID],
    );
  }

  // Get pending check-ins for sync
  Future<List<Map<String, dynamic>>> getPendingCheckins() async {
    final db = await databaseHelper.database;
    return await db.query(
      'attendance_queue',
      where: 'isSynced = ?',
      whereArgs: [0],
    );
  }

  // Mark as synced (or delete)
  Future<void> markCheckinSynced(int id) async {
    final db = await databaseHelper.database;
    await db.update(
      'attendance_queue',
      {'isSynced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
    // Alternatively delete it:
    // await db.delete('attendance_queue', where: 'id = ?', whereArgs: [id]);
  }

  // Clear all tickets (cleanup)
  Future<void> clearTickets() async {
    await databaseHelper.deleteAll('tickets');
  }

  // Get attendance count for an event (offline mode)
  Future<int> getAttendanceCount(int eventId) async {
    final db = await databaseHelper.database;
    final result = await db.query(
      'tickets',
      where: 'eventID = ? AND status = ?',
      whereArgs: [eventId, 'hadir'],
    );
    return result.length;
  }

  // Get total participants for an event (offline mode)
  Future<int> getTotalParticipants(int eventId) async {
    final db = await databaseHelper.database;
    final result = await db.query(
      'tickets',
      where: 'eventID = ? AND status != ?',
      whereArgs: [eventId, 'pending'],
    );
    return result.length;
  }

  // Stream attendance changes from local DB (for offline realtime updates)
  Stream<int> watchAttendanceCount(int eventId) async* {
    // Initial count
    yield await getAttendanceCount(eventId);

    // Poll every 2 seconds to detect local changes
    // This simulates realtime updates for offline mode
    while (true) {
      await Future.delayed(const Duration(seconds: 2));
      yield await getAttendanceCount(eventId);
    }
  }

  // Get local tickets for an event (for offline search/list)
  Future<List<GuestTicketModel>> getLocalTickets(
    int eventId, {
    String? query,
  }) async {
    final db = await databaseHelper.database;

    List<Map<String, dynamic>> results;

    if (query != null && query.isNotEmpty) {
      // Search by name
      results = await db.query(
        'tickets',
        where: 'eventID = ? AND fullName LIKE ?',
        whereArgs: [eventId, '%$query%'],
      );
    } else {
      // Get all tickets for this event
      results = await db.query(
        'tickets',
        where: 'eventID = ?',
        whereArgs: [eventId],
      );
    }

    return results.map((map) => GuestTicketModel.fromJson(map)).toList();
  }

  // Save manual check-in to queue (offline mode)
  Future<void> saveOfflineManualCheckin(
    String guestName,
    int eventId,
    String scannedTime,
  ) async {
    final db = await databaseHelper.database;

    // Find ticket by guest name and event ID
    final tickets = await db.query(
      'tickets',
      where: 'eventID = ? AND fullName = ?',
      whereArgs: [eventId, guestName],
      limit: 1,
    );

    if (tickets.isEmpty) {
      throw Exception('Peserta tidak terdaftar untuk event ini');
    }

    final ticket = tickets.first;
    final ticketID = ticket['id'] as int;

    // Save to attendance queue
    await db.insert('attendance_queue', {
      'ticketID': ticketID,
      'scannedTime': scannedTime,
      'method': 'manual',
      'isSynced': 0,
    });

    // Update ticket status locally
    await db.update(
      'tickets',
      {'status': 'hadir'},
      where: 'id = ?',
      whereArgs: [ticketID],
    );
  }

  // Save face recognition check-in to queue (offline mode)
  // Returns the ticket ID that was successfully matched and saved
  Future<int> saveOfflineFaceCheckin(
    String faceEmbedding,
    int eventId,
    String scannedTime,
  ) async {
    final db = await databaseHelper.database;

    // Get all guests with face embeddings for this event
    final tickets = await db.rawQuery(
      '''
      SELECT t.*, g.faceEmbedding, g.fullName as guestName
      FROM tickets t
      INNER JOIN guests g ON t.guestID = g.id
      WHERE t.eventID = ? AND g.faceEmbedding IS NOT NULL AND g.faceEmbedding != ''
    ''',
      [eventId],
    );

    if (tickets.isEmpty) {
      throw Exception('Peserta tidak terdaftar untuk event ini');
    }

    // Format data to match FaceRecognitionService.findBestMatch() expected format
    final participants = tickets.map((ticket) {
      return {
        'faceEmbedding': ticket['faceEmbedding'],
        'fullName': ticket['guestName'],
        'ticketData': ticket, // Keep original ticket data for later use
      };
    }).toList();

    // Use FaceRecognitionService to find best match (same logic as online mode)
    final faceService = FaceRecognitionService();
    final bestMatch = faceService.findBestMatch(
      faceEmbedding,
      participants,
      threshold: 0.75, // 75% similarity threshold
    );

    if (bestMatch == null) {
      throw Exception('Peserta tidak terdaftar untuk event ini');
    }

    // Extract matched ticket data
    final matchedParticipant = bestMatch['participant'];
    final similarity = bestMatch['similarity'] as double;
    final ticketData = matchedParticipant['ticketData'] as Map<String, dynamic>;

    final ticketID = ticketData['id'] as int;
    final guestName = matchedParticipant['fullName'] as String;

    // Check if already checked in
    final status = ticketData['status'] as String?;
    if (status?.toLowerCase() == 'hadir') {
      throw Exception('Peserta Sudah Check-in Sebelumnya!');
    }

    // Save to attendance queue
    await db.insert('attendance_queue', {
      'ticketID': ticketID,
      'scannedTime': scannedTime,
      'method': 'face',
      'isSynced': 0,
    });

    // Update ticket status locally
    await db.update(
      'tickets',
      {'status': 'hadir'},
      where: 'id = ?',
      whereArgs: [ticketID],
    );

    // Return the matched ticket ID so repository can get full guest data
    return ticketID;
  }

  // Update ticket status and scannedAt (for online check-in sync)
  Future<void> updateTicketStatus(
    int ticketID,
    String status,
    String? scannedAt,
  ) async {
    final db = await databaseHelper.database;
    final Map<String, dynamic> values = {'status': status};
    if (scannedAt != null) {
      values['scannedAt'] = scannedAt;
    }

    await db.update('tickets', values, where: 'id = ?', whereArgs: [ticketID]);
  }
}
