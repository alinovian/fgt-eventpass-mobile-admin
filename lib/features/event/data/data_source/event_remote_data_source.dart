import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_model.dart';
import '../../../../core/constants/api_constants.dart';

/// Abstract interface for remote event data operations
abstract class EventRemoteDataSource {
  Future<List<EventModel>> getEvents();
  Future<EventModel> getEventById(int id);
  Future<EventModel> createEvent({
    required String name,
    required String description,
    required String location,
    required String date,
    required String time,
    required String token,
    required int userID,
  });
  Future<void> updateEvent(int id, Map<String, dynamic> data);
  Future<void> deleteEvent(int id);
}

/// Implementation of EventRemoteDataSource using HTTP client
class EventRemoteDataSourceImpl implements EventRemoteDataSource {
  final http.Client client;
  final SharedPreferences sharedPreferences;

  EventRemoteDataSourceImpl({
    required this.client,
    required this.sharedPreferences,
  });

  /// Retrieves authorization headers with Bearer token
  Future<Map<String, String>> _getHeaders() async {
    final token = sharedPreferences.getString('CACHED_AUTH_TOKEN');
    final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Retrieves all events for authenticated user from remote API
  @override
  Future<List<EventModel>> getEvents() async {
    try {
      final headers = await _getHeaders();
      // Get userID from SharedPreferences
      final userDataJson = sharedPreferences.getString('CACHED_USER_DATA');
      int? userID;

      if (userDataJson != null) {
        final userData = json.decode(userDataJson);
        // Ensure userID is converted to int
        final id = userData['id'];
        userID = id is int ? id : int.tryParse(id.toString());
      }

      // Build URL with userID parameter if available
      final url = userID != null
          ? Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.eventsEndpoint}?userID=$userID',
            )
          : Uri.parse('${ApiConstants.baseUrl}${ApiConstants.eventsEndpoint}');

      final response = await client.get(url, headers: headers);

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        // Handle both array response and object with data property
        if (responseData is List) {
          return responseData
              .map((event) => EventModel.fromJson(event))
              .toList();
        } else if (responseData is Map && responseData.containsKey('data')) {
          final List<dynamic> jsonData = responseData['data'];
          return jsonData.map((event) => EventModel.fromJson(event)).toList();
        } else {
          return [];
        }
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception('Failed to load events: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Retrieves a specific event by ID from remote API
  @override
  Future<EventModel> getEventById(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.eventsEndpoint}/$id'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        return EventModel.fromJson(jsonData['data']);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception('Failed to load event: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Creates a new event on remote API
  @override
  Future<EventModel> createEvent({
    required String name,
    required String description,
    required String location,
    required String date,
    required String time,
    required String token,
    required int userID,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await client.post(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.eventsEndpoint}'),
        headers: headers,
        body: json.encode({
          'userID': userID,
          'name': name,
          'description': description,
          'location': location,
          'date': date,
          'time': time,
          'token': token,
        }),
      );

      if (response.statusCode == 201) {
        final jsonData = json.decode(response.body);
        if (jsonData['data'] != null) {
          return EventModel.fromJson(jsonData['data']);
        } else {
          // Fallback jika backend tidak mengembalikan data
          return EventModel(
            id: DateTime.now().millisecondsSinceEpoch, // Temporary ID
            userID: userID,
            name: name,
            description: description,
            location: location,
            date: date,
            time: time,
            token: token,
          );
        }
      } else if (response.statusCode == 400) {
        final jsonData = json.decode(response.body);
        String errorMessage = 'Failed to create event';
        if (jsonData is Map<String, dynamic> &&
            jsonData.containsKey('messages')) {
          final messages = jsonData['messages'];
          if (messages is Map) {
            // Join all error messages
            errorMessage = messages.values.join('\n');
          } else if (messages is String) {
            errorMessage = messages;
          }
        } else if (jsonData['message'] != null) {
          errorMessage = jsonData['message'];
        }
        // Return plain message
        throw CleanException(errorMessage);
      } else {
        throw CleanException('Failed to create event: ${response.statusCode}');
      }
    } catch (e) {
      if (e is CleanException) rethrow; // Already clean
      if (e.toString().contains('Failed to create event')) rethrow;
      throw CleanException('$e'.replaceAll('Exception: ', ''));
    }
  }

  /// Updates an existing event on remote API
  @override
  Future<void> updateEvent(int id, Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      final response = await client.put(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.eventsEndpoint}/$id'),
        headers: headers,
        body: json.encode(data),
      );

      if (response.statusCode != 200) {
        if (response.statusCode == 400) {
          final jsonData = json.decode(response.body);
          String errorMessage = 'Failed to update event';
          if (jsonData is Map<String, dynamic> &&
              jsonData.containsKey('messages')) {
            final messages = jsonData['messages'];
            if (messages is Map) {
              errorMessage = messages.values.join('\n');
            } else if (messages is String) {
              errorMessage = messages;
            }
          } else if (jsonData['message'] != null) {
            errorMessage = jsonData['message'];
          }
          // Return plain message
          throw CleanException(errorMessage);
        }
        throw CleanException('Failed to update event: ${response.statusCode}');
      }
    } catch (e) {
      if (e is CleanException) rethrow;
      if (e.toString().contains('Failed to update event')) rethrow;
      throw CleanException('$e'.replaceAll('Exception: ', ''));
    }
  }

  /// Deletes an event from remote API
  @override
  Future<void> deleteEvent(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await client.delete(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.eventsEndpoint}/$id'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw CleanException('Failed to delete event: ${response.statusCode}');
      }
    } catch (e) {
      if (e is CleanException) rethrow;
      throw CleanException('Network error: $e'.replaceAll('Exception: ', ''));
    }
  }
}

class CleanException implements Exception {
  final String message;
  CleanException(this.message);
  @override
  String toString() => message;
}
