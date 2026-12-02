import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

/// Service for fetching event attendance statistics
/// Provides real-time attendance tracking from backend API
class AttendanceService {
  /// Get authentication headers with Bearer token
  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('CACHED_AUTH_TOKEN');
    return {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Fetch attendance statistics for a specific event
  /// Returns total registered participants and actual attendees
  Future<Map<String, int>> getAttendanceStats(int eventId) async {
    try {
      final headers = await _getHeaders();
      // Use scanner search endpoint to get full list so we can filter locally
      final url =
          '${ApiConstants.baseUrl}${ApiConstants.scannerSearchEndpoint(eventId)}';
      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['status'] == 200 && jsonData['data'] != null) {
          final List<dynamic> participants = jsonData['data'];

          // Count total participants (exclude pending)
          final totalRegistered = participants
              .where((p) => (p['status'] as String).toLowerCase() != 'pending')
              .length;

          // Count attendees (status 'hadir')
          final totalAttended = participants
              .where((p) => (p['status'] as String).toLowerCase() == 'hadir')
              .length;

          return {
            'attendees': totalAttended,
            'total_participants': totalRegistered,
          };
        } else {
          return {'attendees': 0, 'total_participants': 0};
        }
      } else {
        return {'attendees': 0, 'total_participants': 0};
      }
    } on TimeoutException {
      return {'attendees': 0, 'total_participants': 0};
    } catch (e) {
      return {'attendees': 0, 'total_participants': 0};
    }
  }
}
