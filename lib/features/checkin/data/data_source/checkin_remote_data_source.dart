// ignore_for_file: unused_local_variable

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/face_recognition_service.dart';
import '../models/guest_ticket_model.dart';
import '../models/scan_result_model.dart';

/// Remote data source for online check-in operations via HTTP API
abstract class CheckinRemoteDataSource {
  Future<ScanResultModel> scanQRCode(
    String qrCode,
    int eventId,
    String token, {
    String? scannedTime,
  });
  Future<ScanResultModel> manualCheckin(
    String guestName,
    int eventId,
    String token, {
    String? scannedTime,
    int? guestId,
  });
  Future<ScanResultModel> faceRecognitionCheckin(
    String faceEmbedding,
    int eventId,
    String token,
  );
  Future<List<GuestTicketModel>> searchParticipants(
    int eventId,
    String token, {
    String? query,
  });
}

class CheckinRemoteDataSourceImpl implements CheckinRemoteDataSource {
  final http.Client client;

  CheckinRemoteDataSourceImpl({required this.client});

  @override
  Future<ScanResultModel> scanQRCode(
    String qrCode,
    int eventId,
    String token, {
    String? scannedTime,
  }) async {
    try {
      final body = {'qrcode': qrCode, 'eventID': eventId};

      // Add scannedTime if provided (for offline sync)
      if (scannedTime != null) {
        body['scannedTime'] = scannedTime;
      }

      final response = await client
          .post(
            Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.scannerScanEndpoint}',
            ),
            headers: {
              ...ApiConstants.defaultHeaders,
              'Authorization': 'Bearer $token',
            },
            body: json.encode(body),
          )
          .timeout(ApiConstants.requestTimeout);

      final responseData = json.decode(response.body);

      // Parse response menggunakan status dari JSON body, bukan HTTP status code
      final result = ScanResultModel.fromJson(responseData);

      return result;
    } catch (e) {
      return ScanResultModel(
        success: false,
        message: 'Network error occurred: ${e.toString()}',
      );
    }
  }

  @override
  Future<ScanResultModel> manualCheckin(
    String guestName,
    int eventId,
    String token, {
    String? scannedTime,
    int? guestId,
  }) async {
    try {
      final body = {'guestName': guestName, 'eventID': eventId};
      if (guestId != null) {
        body['guestID'] = guestId;
      }

      // Add scannedTime if provided (for offline sync)
      if (scannedTime != null) {
        body['scannedTime'] = scannedTime;
      }

      final response = await client
          .post(
            Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.scannerManualEndpoint}',
            ),
            headers: {
              ...ApiConstants.defaultHeaders,
              'Authorization': 'Bearer $token',
            },
            body: json.encode(body),
          )
          .timeout(ApiConstants.requestTimeout);

      final responseData = json.decode(response.body);

      // Parse response menggunakan status dari JSON body, bukan HTTP status code
      final result = ScanResultModel.fromJson(responseData);

      return result;
    } catch (e) {
      return ScanResultModel(
        success: false,
        message: 'Network error occurred: ${e.toString()}',
      );
    }
  }

  @override
  Future<ScanResultModel> faceRecognitionCheckin(
    String faceEmbedding,
    int eventId,
    String token,
  ) async {
    try {
      // Step 1: Get participants data from backend
      final response = await client
          .post(
            Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.scannerFaceEndpoint}',
            ),
            headers: {
              ...ApiConstants.defaultHeaders,
              'Authorization': 'Bearer $token',
            },
            body: json.encode({
              'faceEmbedding': faceEmbedding,
              'eventID': eventId,
            }),
          )
          .timeout(ApiConstants.requestTimeout);

      final responseData = json.decode(response.body);

      if (response.statusCode != 200) {
        return ScanResultModel(
          success: false,
          message: responseData['message'] ?? 'Gagal mengambil data peserta',
        );
      }

      // Step 2: Get participants and perform face comparison on frontend
      final participants =
          responseData['data']['participants'] as List<dynamic>;

      if (participants.isEmpty) {
        return const ScanResultModel(
          success: false,
          message: 'Peserta tidak terdaftar untuk event ini',
        );
      }

      // Step 3: Find best match using FaceRecognitionService
      final faceService = FaceRecognitionService();
      final bestMatch = faceService.findBestMatch(
        faceEmbedding,
        participants,
        threshold: 0.75,
      );

      if (bestMatch == null) {
        return const ScanResultModel(
          success: false,
          message: 'Wajah tidak dikenali atau tidak terdaftar untuk event ini',
        );
      }

      // Step 4: Perform manual checkin for matched participant
      final matchedParticipant = bestMatch['participant'];
      final similarity = bestMatch['similarity'];

      // Use manual checkin endpoint for the matched participant
      final checkinResponse = await client
          .post(
            Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.scannerManualEndpoint}',
            ),
            headers: {
              ...ApiConstants.defaultHeaders,
              'Authorization': 'Bearer $token',
            },
            body: json.encode({
              'guestName': matchedParticipant['fullName'],
              'eventID': eventId,
            }),
          )
          .timeout(ApiConstants.requestTimeout);

      final checkinData = json.decode(checkinResponse.body);

      if (checkinResponse.statusCode == 200) {
        return ScanResultModel.fromJson(checkinData);
      } else {
        return ScanResultModel(
          success: false,
          message: checkinData['message'] ?? 'Check-in failed',
        );
      }
    } catch (e) {
      // Handle network and other errors
      String errorMessage =
          'Terjadi kesalahan jaringan saat memproses face recognition';

      if (e.toString().contains('TimeoutException')) {
        errorMessage =
            'Timeout: Proses face recognition memakan waktu terlalu lama';
      } else if (e.toString().contains('SocketException')) {
        errorMessage =
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      }

      return ScanResultModel(success: false, message: errorMessage);
    }
  }

  @override
  Future<List<GuestTicketModel>> searchParticipants(
    int eventId,
    String token, {
    String? query,
  }) async {
    try {
      final uri = Uri.parse(
        '${ApiConstants.baseUrl}${ApiConstants.scannerSearchEndpoint(eventId)}',
      );
      final uriWithQuery = query != null
          ? uri.replace(queryParameters: {'q': query})
          : uri;

      final response = await client
          .get(
            uriWithQuery,
            headers: {
              ...ApiConstants.defaultHeaders,
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final List<dynamic> data = responseData['data'] ?? [];
        return data.map((json) => GuestTicketModel.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}
