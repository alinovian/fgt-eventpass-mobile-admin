import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_constants.dart';

abstract class CategoryRemoteDataSource {
  Future<List<Map<String, dynamic>>> getCategories();
}

class CategoryRemoteDataSourceImpl implements CategoryRemoteDataSource {
  final http.Client client;
  final SharedPreferences sharedPreferences;

  CategoryRemoteDataSourceImpl({
    required this.client,
    required this.sharedPreferences,
  });

  @override
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      // Try multiple possible token keys for backward compatibility
      String? token = sharedPreferences.getString('CACHED_AUTH_TOKEN');
      token ??= sharedPreferences.getString('auth_token');
      token ??= sharedPreferences.getString('token');

      if (token == null) {
        throw Exception('No authentication token found. Please login first.');
      }

      final response = await client
          .get(
            Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.categoriesEndpoint}',
            ),
            headers: {
              ...ApiConstants.defaultHeaders,
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200) {
        final responseBody = json.decode(response.body);

        // Handle response structure based on API
        if (responseBody['status'] == 200) {
          final data = responseBody['data'] as List;
          return data.cast<Map<String, dynamic>>();
        } else {
          throw Exception(
            'API Error: ${responseBody['message'] ?? 'Unknown error'}',
          );
        }
      } else {
        throw Exception(
          'Failed to fetch categories: HTTP ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
}
