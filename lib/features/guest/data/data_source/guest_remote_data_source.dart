import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/guest_model.dart';
import '../../../../core/constants/api_constants.dart';

/// Abstract interface for remote guest data operations
abstract class GuestRemoteDataSource {
  Future<List<GuestModel>> getGuests();
  Future<List<GuestModel>> getGuestsByUserId(int userId);
  Future<List<GuestModel>> getEventParticipants(int eventId);
  Future<GuestModel> getGuestById(int id);
  Future<GuestModel> createGuest(GuestModel guest, {File? photo});
  Future<GuestModel> updateGuest(GuestModel guest, {File? photo});
  Future<void> deleteGuest(int id);
  Future<String> createEventGuest({
    required int eventId,
    required int guestId,
    required int categoryId,
  });
  Future<List<GuestModel>> getPendingGuests(int eventId);
  Future<void> validateGuest(int ticketId, String action, {int? categoryId});
}

/// Implementation of GuestRemoteDataSource using HTTP client
class GuestRemoteDataSourceImpl implements GuestRemoteDataSource {
  final http.Client client;
  final SharedPreferences sharedPreferences;

  GuestRemoteDataSourceImpl({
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

  /// Retrieves headers for multipart/form-data requests
  Future<Map<String, String>> _getMultipartHeaders() async {
    final token = sharedPreferences.getString('CACHED_AUTH_TOKEN');
    final headers = <String, String>{'ngrok-skip-browser-warning': 'true'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Retrieves all guests from remote API
  @override
  Future<List<GuestModel>> getGuests() async {
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.guestsEndpoint}'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        // Handle both array response and object with data property
        if (responseData is List) {
          return responseData
              .map((guest) => GuestModel.fromJson(guest))
              .toList();
        } else if (responseData is Map && responseData.containsKey('data')) {
          final List<dynamic> jsonData = responseData['data'];
          return jsonData.map((guest) => GuestModel.fromJson(guest)).toList();
        } else {
          return [];
        }
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception('Failed to load guests: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Retrieves guests filtered by user ID from remote API
  @override
  Future<List<GuestModel>> getGuestsByUserId(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.guestsEndpoint}?userID=$userId',
        ),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData is List) {
          return responseData
              .map((guest) => GuestModel.fromJson(guest))
              .toList();
        } else if (responseData is Map && responseData.containsKey('data')) {
          final List<dynamic> jsonData = responseData['data'];
          return jsonData.map((guest) => GuestModel.fromJson(guest)).toList();
        } else {
          return [];
        }
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception('Failed to load guests: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Retrieves event participants (guests with tickets) from remote API
  @override
  Future<List<GuestModel>> getEventParticipants(int eventId) async {
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.eventParticipantsEndpoint(eventId)}',
        ),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData is Map && responseData.containsKey('data')) {
          final List<dynamic> jsonData = responseData['data'];
          return jsonData
              .map((participant) => GuestModel.fromJson(participant))
              .toList();
        } else if (responseData is List) {
          return responseData
              .map((participant) => GuestModel.fromJson(participant))
              .toList();
        } else {
          return [];
        }
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception(
          'Failed to load event participants: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Retrieves a specific guest by ID from remote API
  @override
  Future<GuestModel> getGuestById(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.guestDetailEndpoint(id)}',
        ),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final guestData = jsonData['data'] ?? jsonData;
        return GuestModel.fromJson(guestData);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else if (response.statusCode == 404) {
        throw Exception('Guest not found');
      } else {
        throw Exception('Failed to load guest: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Creates a new guest on remote API with optional photo
  @override
  Future<GuestModel> createGuest(GuestModel guest, {File? photo}) async {
    try {
      final headers = await _getMultipartHeaders();

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.guestsEndpoint}'),
      );

      request.headers.addAll(headers);

      // Add form fields
      request.fields['userID'] = guest.userID.toString();
      request.fields['fullName'] = guest.fullName;
      request.fields['affiliation'] = guest.affiliation;
      request.fields['email'] = guest.email;
      request.fields['phone'] = guest.phone;
      if (guest.faceEmbedding != null) {
        request.fields['faceEmbedding'] = guest.faceEmbedding!;
      }

      // Add photo if provided
      if (photo != null) {
        request.files.add(
          await http.MultipartFile.fromPath('photo', photo.path),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        final jsonData = json.decode(response.body);
        final guestData = jsonData['data'] ?? jsonData;
        return GuestModel.fromJson(guestData);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        final errorData = json.decode(response.body);
        final errorMessage = errorData['message'] ?? 'Failed to create guest';
        throw Exception('Failed to create guest: $errorMessage');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Updates an existing guest on remote API
  @override
  Future<GuestModel> updateGuest(GuestModel guest, {File? photo}) async {
    print(
      'DEBUG: Entering updateGuest with photo=${photo != null}',
    ); // Debug log
    try {
      if (photo != null) {
        // Use MultipartRequest for updates with photo
        final headers = await _getMultipartHeaders();
        final request = http.MultipartRequest(
          'POST',
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.guestDetailEndpoint(guest.id)}',
          ),
        );

        request.headers.addAll(headers);
        request.fields['_method'] = 'PUT'; // Method spoofing for PHP

        // Add form fields
        request.fields['userID'] = guest.userID.toString();
        request.fields['fullName'] = guest.fullName;
        request.fields['affiliation'] = guest.affiliation;
        request.fields['email'] = guest.email;
        request.fields['phone'] = guest.phone;
        if (guest.faceEmbedding != null) {
          request.fields['faceEmbedding'] = guest.faceEmbedding!;
        }

        request.files.add(
          await http.MultipartFile.fromPath('photo', photo.path),
        );

        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);

        print('DEBUG: Photo update response status: ${response.statusCode}');
        print(
          'DEBUG: Photo update response body (first 100): ${response.body.length > 100 ? response.body.substring(0, 100) : response.body}',
        );

        if (response.statusCode == 200) {
          try {
            final jsonData = json.decode(response.body);
            final guestData = jsonData['data'] ?? jsonData;
            return GuestModel.fromJson(guestData);
          } catch (e) {
            final bodySnippet = response.body.length > 500
                ? response.body.substring(0, 500)
                : response.body;
            throw Exception(
              'CRITICAL_JSON_ERROR (PHOTO): $e | Body: $bodySnippet',
            );
          }
        } else if (response.statusCode == 401) {
          throw Exception('Authentication failed');
        } else {
          String? errorMessage;
          try {
            final errorData = json.decode(response.body);
            errorMessage = errorData['message'] ?? 'Failed to update guest';
            throw Exception(errorMessage);
          } catch (e) {
            if (errorMessage != null && e.toString().contains(errorMessage))
              rethrow;
            final bodySnippet = response.body.length > 500
                ? response.body.substring(0, 500)
                : response.body;
            throw Exception(
              'CRITICAL_SERVER_ERROR (PHOTO) ${response.statusCode}: $e | Body: $bodySnippet',
            );
          }
        }
      } else {
        // Use existing JSON update for non-photo updates
        final headers = await _getHeaders();
        final response = await client.put(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.guestDetailEndpoint(guest.id)}',
          ),
          headers: headers,
          body: json.encode(guest.toUpdateJson()),
        );

        print('DEBUG: JSON update response status: ${response.statusCode}');
        print(
          'DEBUG: JSON update response body (first 100): ${response.body.length > 100 ? response.body.substring(0, 100) : response.body}',
        );

        if (response.statusCode == 200) {
          try {
            final jsonData = json.decode(response.body);
            final guestData = jsonData['data'] ?? jsonData;
            return GuestModel.fromJson(guestData);
          } catch (e) {
            final bodySnippet = response.body.length > 500
                ? response.body.substring(0, 500)
                : response.body;
            throw Exception(
              'CRITICAL_JSON_ERROR (NO_PHOTO): $e | Body: $bodySnippet',
            );
          }
        } else if (response.statusCode == 401) {
          throw Exception('Authentication failed');
        } else if (response.statusCode == 404) {
          throw Exception('Guest not found');
        } else {
          String? errorMessage;
          try {
            final errorData = json.decode(response.body);
            errorMessage = errorData['message'] ?? 'Failed to update guest';
            throw Exception(errorMessage);
          } catch (e) {
            if (errorMessage != null && e.toString().contains(errorMessage))
              rethrow;
            final bodySnippet = response.body.length > 500
                ? response.body.substring(0, 500)
                : response.body;
            throw Exception(
              'CRITICAL_SERVER_ERROR (NO_PHOTO) ${response.statusCode}: $e | Body: $bodySnippet',
            );
          }
        }
      }
    } catch (e) {
      if (e.toString().contains('CRITICAL'))
        rethrow; // Don't wrap debugging errors
      if (e.toString().contains('Exception:')) {
        throw Exception(e.toString().replaceAll('Exception: ', ''));
      }
      throw Exception('$e');
    }
  }

  /// Deletes a guest from remote API
  @override
  Future<void> deleteGuest(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await client.delete(
        Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.guestDetailEndpoint(id)}',
        ),
        headers: headers,
      );

      if (response.statusCode == 200) {
        // Success
        return;
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else if (response.statusCode == 404) {
        throw Exception('Guest not found');
      } else {
        throw Exception('Failed to delete guest: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Creates event-guest relationship (ticket) on remote API
  /// Returns QR code generated by server
  @override
  Future<String> createEventGuest({
    required int eventId,
    required int guestId,
    required int categoryId,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await client.post(
        Uri.parse('${ApiConstants.baseUrl}/tickets'),
        headers: headers,
        body: jsonEncode({
          'eventID': eventId,
          'guestID': guestId,
          'categoryID': categoryId,
        }),
      );

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        if (responseData['qrcode'] != null) {
          return responseData['qrcode'];
        } else {
          throw Exception('QR code not returned from server');
        }
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        final responseData = jsonDecode(response.body);
        throw Exception(
          'Failed to create event guest: ${responseData['message'] ?? 'Unknown error'}',
        );
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  @override
  Future<List<GuestModel>> getPendingGuests(int eventId) async {
    try {
      final headers = await _getHeaders();
      final response = await client.get(
        Uri.parse('${ApiConstants.baseUrl}/tickets/pending/$eventId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData is Map && responseData.containsKey('data')) {
          final List<dynamic> jsonData = responseData['data'];
          return jsonData.map((g) => GuestModel.fromJson(g)).toList();
        }
        return [];
      } else {
        throw Exception(
          'Failed to load pending guests: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  @override
  Future<void> validateGuest(
    int ticketId,
    String action, {
    int? categoryId,
  }) async {
    try {
      final headers = await _getHeaders();
      final body = <String, dynamic>{'ticketID': ticketId, 'action': action};
      if (categoryId != null) {
        body['categoryID'] = categoryId;
      }

      final response = await client.post(
        Uri.parse('${ApiConstants.baseUrl}/tickets/validate'),
        headers: headers,
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Failed to validate guest');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
}
