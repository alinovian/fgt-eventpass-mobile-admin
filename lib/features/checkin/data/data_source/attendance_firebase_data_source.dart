import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

/// Data source for managing realtime attendance tracking in Firebase
class AttendanceFirebaseDataSource {
  final FirebaseDatabase _db;

  AttendanceFirebaseDataSource({FirebaseDatabase? db})
    : _db = db ?? FirebaseDatabase.instance;

  /// Returns a stream of the attendance count for a specific event
  /// Path: attendance/event_{eventId}/logs
  Stream<int> getAttendanceCountStream(int eventId) {
    final ref = _db.ref('attendance/event_$eventId/logs');
    return ref.onValue.map((event) {
      if (event.snapshot.value == null) {
        return 0;
      }
      try {
        final data = event.snapshot.value;
        if (data is Map) {
          return data.length;
        } else if (data is List) {
          // Handle case where logs might be storing as list (though less likely with push keys)
          return data.where((e) => e != null).length;
        }
        return 0;
      } catch (e) {
        debugPrint('Error parsing attendance count: $e');
        return 0;
      }
    });
  }

  /// Updates the attendance log in Firebase
  /// This should be called after a successful API check-in
  /// [timestamp] - Optional: Use this timestamp instead of creating new one (for offline sync)
  Future<void> logAttendance(
    int eventId,
    Map<String, dynamic> guestData, {
    String? eventName,
    String? timestamp,
  }) async {
    try {
      final ref = _db.ref('attendance/event_$eventId/logs');

      // Use provided timestamp or create new one
      final DateTime now;
      final String timeString;
      final int timestampEpoch;

      if (timestamp != null) {
        // Parse provided timestamp (format: HH:mm:ss)
        final timeParts = timestamp.split(':');
        if (timeParts.length == 3) {
          final hour = int.tryParse(timeParts[0]) ?? DateTime.now().hour;
          final minute = int.tryParse(timeParts[1]) ?? DateTime.now().minute;
          final second = int.tryParse(timeParts[2]) ?? DateTime.now().second;

          now = DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
            hour,
            minute,
            second,
          );
          timeString = timestamp; // Use original format
          timestampEpoch = now.millisecondsSinceEpoch;
        } else {
          // Invalid format, fallback to current time
          now = DateTime.now();
          timeString =
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
          timestampEpoch = now.millisecondsSinceEpoch;
        }
      } else {
        // Create new timestamp for online check-in
        now = DateTime.now();
        timeString =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
        timestampEpoch = now.millisecondsSinceEpoch;
      }

      // Use push() to generate a unique key for each log entry
      await ref.push().set({
        ...guestData,
        'eventName': eventName ?? 'Unknown Event',
        'timestamp': timeString,
        'timestamp_epoch': timestampEpoch,
        'method': guestData['method'] ?? 'unknown', // qr, manual, face
      });

      // Update lastUpdated timestamp at event level
      await _db
          .ref('attendance/event_$eventId/lastUpdated')
          .set(timestampEpoch);
    } catch (e) {
      // Error logging attendance to Firebase
      // We don't throw here to avoid disrupting the user experience if Firebase fails
      // but API succeeded.
    }
  }

  /// Deletes all attendance logs for a specific guest across all events
  /// This should be called when a guest is deleted to maintain data consistency
  Future<void> deleteGuestLogs(int guestId) async {
    try {
      debugPrint('\n========================================');
      debugPrint('FIREBASE: Starting deletion of logs for guestId: $guestId');
      debugPrint('========================================');

      // Get all attendance events
      final attendanceRef = _db.ref('attendance');
      debugPrint('FIREBASE: Fetching data from Firebase...');
      final snapshot = await attendanceRef.get();

      if (snapshot.value == null) {
        debugPrint('FIREBASE: ❌ No attendance data found in Firebase');
        return;
      }

      debugPrint('FIREBASE: ✓ Data retrieved from Firebase');
      final data = snapshot.value;

      if (data is! Map) {
        debugPrint(
          'FIREBASE: ❌ Attendance data is not a Map, type: ${data.runtimeType}',
        );
        return;
      }

      debugPrint('FIREBASE: Found ${data.keys.length} keys in attendance node');
      int deletedCount = 0;
      int checkedLogs = 0;

      // Iterate through all events
      for (final eventKey in data.keys) {
        final eventKeyStr = eventKey.toString();
        if (!eventKeyStr.startsWith('event_')) {
          debugPrint('FIREBASE: Skipping non-event key: $eventKeyStr');
          continue;
        }

        debugPrint('\nFIREBASE: 📂 Checking event: $eventKeyStr');

        final eventData = data[eventKey];
        if (eventData is! Map) {
          debugPrint('FIREBASE: ❌ Event data is not a Map');
          continue;
        }

        if (!eventData.containsKey('logs')) {
          debugPrint('FIREBASE: ⚠️ No logs key found in $eventKeyStr');
          continue;
        }

        final logs = eventData['logs'];
        if (logs is! Map) {
          debugPrint(
            'FIREBASE: ❌ Logs in $eventKeyStr is not a Map, type: ${logs.runtimeType}',
          );
          continue;
        }

        debugPrint('FIREBASE: Found ${logs.keys.length} logs in $eventKeyStr');

        // Find and delete logs matching guestId
        for (final logKey in logs.keys) {
          final log = logs[logKey];
          checkedLogs++;

          if (log is! Map) {
            debugPrint('FIREBASE: ⚠️ Log $logKey is not a Map, skipping');
            continue;
          }

          // Debug: Print log details
          final logGuestId = log['guestId'];
          final logGuestName = log['guestName'];
          debugPrint(
            'FIREBASE:   Checking log $logKey: guestId=$logGuestId (${logGuestId.runtimeType}), guestName=$logGuestName',
          );

          // Check guestId with type conversion to handle both int and string
          bool isMatch = false;

          if (logGuestId is int) {
            isMatch = logGuestId == guestId;
            debugPrint(
              'FIREBASE:     Comparing int: $logGuestId == $guestId ? $isMatch',
            );
          } else if (logGuestId is String) {
            final parsed = int.tryParse(logGuestId);
            isMatch = parsed == guestId;
            debugPrint(
              'FIREBASE:     Comparing string: parsed($logGuestId)=$parsed == $guestId ? $isMatch',
            );
          } else if (logGuestId != null) {
            isMatch = logGuestId.toString() == guestId.toString();
            debugPrint(
              'FIREBASE:     Comparing toString: ${logGuestId.toString()} == ${guestId.toString()} ? $isMatch',
            );
          } else {
            debugPrint('FIREBASE:     ⚠️ guestId is null in this log');
          }

          if (isMatch) {
            debugPrint('FIREBASE:   🎯 MATCH FOUND! Deleting log $logKey...');
            try {
              await _db.ref('attendance/$eventKeyStr/logs/$logKey').remove();
              deletedCount++;
              debugPrint('FIREBASE:   ✅ Successfully deleted log $logKey');
            } catch (deleteError) {
              debugPrint(
                'FIREBASE:   ❌ Failed to delete log $logKey: $deleteError',
              );
            }
          }
        }
      }

      debugPrint('\n========================================');
      debugPrint('FIREBASE: DELETION SUMMARY');
      debugPrint('Total logs checked: $checkedLogs');
      debugPrint('Total logs deleted: $deletedCount');
      debugPrint('Target guestId: $guestId');
      debugPrint('========================================\n');
    } catch (e, stackTrace) {
      debugPrint('\n❌❌❌ FIREBASE ERROR ❌❌❌');
      debugPrint('Error deleting guest logs from Firebase: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('❌❌❌❌❌❌❌❌❌❌❌❌❌❌❌\n');
      // Don't throw to avoid disrupting the delete operation
    }
  }

  /// Deletes all attendance logs for a specific event
  /// This should be called when an event is deleted to maintain data consistency
  Future<void> deleteEventLogs(int eventId) async {
    try {
      debugPrint('\n========================================');
      debugPrint('FIREBASE: Starting deletion of logs for eventId: $eventId');
      debugPrint('========================================');

      // Reference to the specific event's attendance data
      final eventRef = _db.ref('attendance/event_$eventId');
      debugPrint('FIREBASE: Fetching data from Firebase for event_$eventId...');
      
      final snapshot = await eventRef.get();

      if (snapshot.value == null) {
        debugPrint('FIREBASE: ❌ No attendance data found for event_$eventId');
        return;
      }

      debugPrint('FIREBASE: ✓ Data found for event_$eventId');
      final eventData = snapshot.value;

      if (eventData is! Map) {
        debugPrint(
          'FIREBASE: ❌ Event data is not a Map, type: ${eventData.runtimeType}',
        );
        return;
      }

      int totalItems = 0;
      if (eventData.containsKey('logs')) {
        final logs = eventData['logs'];
        if (logs is Map) {
          totalItems = logs.keys.length;
          debugPrint('FIREBASE: Found $totalItems attendance logs to delete');
        }
      }

      // Delete the entire event node
      debugPrint('FIREBASE: 🗑️ Deleting entire event_$eventId node...');
      await eventRef.remove();
      debugPrint('FIREBASE: ✅ Successfully deleted event_$eventId node');

      debugPrint('\n========================================');
      debugPrint('FIREBASE: EVENT DELETION SUMMARY');
      debugPrint('Event ID: $eventId');
      debugPrint('Total logs deleted: $totalItems');
      debugPrint('========================================\n');
    } catch (e, stackTrace) {
      debugPrint('\n❌❌❌ FIREBASE ERROR ❌❌❌');
      debugPrint('Error deleting event logs from Firebase: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('❌❌❌❌❌❌❌❌❌❌❌❌❌❌❌\n');
      // Don't throw to avoid disrupting the delete operation
    }
  }
}
