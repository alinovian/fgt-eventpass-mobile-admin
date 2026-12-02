import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/report_model.dart';
import '../models/report_detail_model.dart';

abstract class ReportRemoteDataSource {
  Future<List<ReportModel>> getReports();
  Future<ReportDetailModel> getReportDetail(int eventId);
  Future<Map<String, int>> getRealStats(int eventId);
}

class ReportRemoteDataSourceImpl implements ReportRemoteDataSource {
  @override
  Future<List<ReportModel>> getReports() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('CACHED_AUTH_TOKEN');

      if (token == null) {
        throw Exception('Token tidak ditemukan. Silakan login ulang.');
      }

      final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
      headers['Authorization'] = 'Bearer $token';

      final url = '${ApiConstants.baseUrl}${ApiConstants.reportsEndpoint}';
      final response = await http.get(Uri.parse(url), headers: headers);

      if (response.statusCode == 200) {
        final dynamic decoded = json.decode(response.body);

        // Handle if response is wrapped in data field
        final List<dynamic> jsonList = decoded is List
            ? decoded
            : (decoded['data'] ?? []);

        if (jsonList.isEmpty) {
          return [];
        }

        return jsonList.map((e) => ReportModel.fromJson(e)).toList();
      } else if (response.statusCode == 401) {
        throw Exception('Sesi berakhir. Silakan login ulang.');
      } else {
        final errorBody = json.decode(response.body);
        final errorMessage = errorBody['message'] ?? 'Gagal memuat laporan';
        throw Exception('$errorMessage (Status: ${response.statusCode})');
      }
    } catch (e) {
      if (e.toString().contains('Exception:')) {
        rethrow;
      }
      throw Exception('Gagal terhubung ke server: ${e.toString()}');
    }
  }

  @override
  Future<ReportDetailModel> getReportDetail(int eventId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('CACHED_AUTH_TOKEN');

      if (token == null) {
        throw Exception('Token tidak ditemukan. Silakan login ulang.');
      }

      final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
      headers['Authorization'] = 'Bearer $token';

      // Get event detail and statistics
      final detailUrl =
          '${ApiConstants.baseUrl}${ApiConstants.reportsEndpoint}/$eventId';
      final detailResponse = await http.get(
        Uri.parse(detailUrl),
        headers: headers,
      );

      if (detailResponse.statusCode != 200) {
        if (detailResponse.statusCode == 401) {
          throw Exception('Sesi berakhir. Silakan login ulang.');
        }
        final errorBody = json.decode(detailResponse.body);
        final errorMessage =
            errorBody['message'] ?? 'Gagal memuat detail laporan';
        throw Exception('$errorMessage (Status: ${detailResponse.statusCode})');
      }

      final detailData = json.decode(detailResponse.body);

      // Get attendance logs
      final logsUrl =
          '${ApiConstants.baseUrl}${ApiConstants.reportsEndpoint}/$eventId/logs';
      final logsResponse = await http.get(Uri.parse(logsUrl), headers: headers);

      List<dynamic> logsData = [];
      if (logsResponse.statusCode == 200) {
        final logsBody = json.decode(logsResponse.body);
        logsData = logsBody is List ? logsBody : (logsBody['data'] ?? []);
      }

      // Combine data
      final combinedData = {
        'event': detailData['event'],
        'statistics': detailData['statistics'],
        'attendance_logs': logsData,
      };

      return ReportDetailModel.fromJson(combinedData);
    } catch (e) {
      if (e.toString().contains('Exception:')) {
        rethrow;
      }
      throw Exception('Gagal terhubung ke server: ${e.toString()}');
    }
  }

  @override
  Future<Map<String, int>> getRealStats(int eventId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('CACHED_AUTH_TOKEN');
      if (token == null) return {'total': 0, 'present': 0};

      final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
      headers['Authorization'] = 'Bearer $token';

      final url =
          '${ApiConstants.baseUrl}${ApiConstants.scannerSearchEndpoint(eventId)}';
      final response = await http.get(Uri.parse(url), headers: headers);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final List<dynamic> participants = jsonData['data'] ?? [];

        final totalRegistered = participants
            .where((p) => (p['status'] as String).toLowerCase() != 'pending')
            .length;

        final totalPresent = participants
            .where((p) => (p['status'] as String).toLowerCase() == 'hadir')
            .length;

        return {'total': totalRegistered, 'present': totalPresent};
      }
      return {'total': 0, 'present': 0};
    } catch (e) {
      return {'total': 0, 'present': 0};
    }
  }
}
