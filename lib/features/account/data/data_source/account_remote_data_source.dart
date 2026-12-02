import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/account_model.dart';

abstract class AccountRemoteDataSource {
  Future<AccountModel> getUserProfile();
  Future<bool> updateProfile(String name, String email);
  Future<bool> changePassword(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  );
}

class AccountRemoteDataSourceImpl implements AccountRemoteDataSource {
  final http.Client client;
  final SharedPreferences sharedPreferences;

  AccountRemoteDataSourceImpl({
    required this.client,
    required this.sharedPreferences,
  });

  Future<Map<String, String>> _getHeaders() async {
    final token = sharedPreferences.getString('CACHED_AUTH_TOKEN');
    final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  @override
  Future<AccountModel> getUserProfile() async {
    final token = sharedPreferences.getString('CACHED_AUTH_TOKEN');

    if (token == null) {
      throw Exception('No auth token found');
    }

    final headers = await _getHeaders();
    final response = await client.get(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.profileEndpoint}'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return AccountModel.fromJson(data);
    } else if (response.statusCode == 401) {
      throw Exception('Authentication failed');
    } else {
      throw Exception('Failed to load user profile');
    }
  }

  @override
  Future<bool> updateProfile(String name, String email) async {
    final token = sharedPreferences.getString('CACHED_AUTH_TOKEN');

    if (token == null) {
      throw Exception('No auth token found');
    }

    final headers = await _getHeaders();
    final response = await client.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.updateProfileEndpoint}'),
      headers: headers,
      body: json.encode({'fullName': name, 'email': email}),
    );

    if (response.statusCode == 200) {
      return true;
    } else if (response.statusCode == 401) {
      throw Exception('Authentication failed');
    } else {
      final data = json.decode(response.body);
      throw Exception(data['message'] ?? 'Failed to update profile');
    }
  }

  @override
  Future<bool> changePassword(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    final token = sharedPreferences.getString('CACHED_AUTH_TOKEN');

    if (token == null) {
      throw Exception('No auth token found');
    }

    if (newPassword != confirmPassword) {
      throw Exception('Password baru dan konfirmasi password tidak cocok');
    }

    final headers = await _getHeaders();
    final response = await client.post(
      Uri.parse(
        '${ApiConstants.baseUrl}${ApiConstants.changePasswordEndpoint}',
      ),
      headers: headers,
      body: json.encode({
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      }),
    );

    if (response.statusCode == 200) {
      return true;
    } else if (response.statusCode == 401) {
      throw Exception('Authentication failed');
    } else {
      final data = json.decode(response.body);
      throw Exception(data['message'] ?? 'Failed to change password');
    }
  }
}
