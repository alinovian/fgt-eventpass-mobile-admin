import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/constants/api_constants.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> login(String email, String password);
  Future<UserModel> register(String fullName, String email, String password);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final http.Client client;

  AuthRemoteDataSourceImpl({required this.client});

  @override
  Future<UserModel> login(String email, String password) async {
    final url = Uri.parse(ApiConstants.baseUrl + ApiConstants.loginEndpoint);

    try {
      final response = await client.post(
        url,
        headers: ApiConstants.defaultHeaders,
        body: jsonEncode({
          'email': email,
          'password': password,
          'role': 'admin',
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return UserModel.fromJson(body['data'], token: body['token']);
      } else {
        // Samakan parsing error dengan register
        final msg = body['messages'] is Map
            ? body['messages'].values.first
            : body['messages'] ?? 'Login Gagal';
        throw Exception(msg);
      }
    } catch (e) {
      // Jika error sudah Exception dari backend, teruskan saja
      if (e is Exception && e.toString().contains('Exception:')) {
        rethrow;
      }
      throw Exception('Network Error: $e');
    }
  }

  @override
  Future<UserModel> register(
    String fullName,
    String email,
    String password,
  ) async {
    final url = Uri.parse(ApiConstants.baseUrl + ApiConstants.registerEndpoint);

    try {
      final response = await client.post(
        url,
        headers: ApiConstants.defaultHeaders,
        body: jsonEncode({
          'fullName': fullName,
          'email': email,
          'password': password,
          'role': 'admin',
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return UserModel(email: email, fullName: fullName);
      } else {
        // Handle format error validasi CI4
        final msg = body['messages'] is Map
            ? body['messages'].values.first
            : body['messages'];
        throw Exception(msg ?? 'Registrasi Gagal');
      }
    } catch (e) {
      throw Exception('Network Error: $e');
    }
  }
}
