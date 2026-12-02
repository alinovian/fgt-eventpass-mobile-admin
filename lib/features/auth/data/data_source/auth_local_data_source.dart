import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/user.dart';
import '../models/user_model.dart';

abstract class AuthLocalDataSource {
  Future<void> cacheToken(String token);
  Future<String?> getToken();
  Future<void> clearToken();
  Future<User?> getCachedUser();
  Future<void> cacheUser(User user);
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String cachedTokenKey = 'CACHED_AUTH_TOKEN';
  static const String cachedUserKey = 'CACHED_USER_DATA';

  AuthLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<void> cacheToken(String token) {
    return sharedPreferences.setString(cachedTokenKey, token);
  }

  @override
  Future<String?> getToken() {
    return Future.value(sharedPreferences.getString(cachedTokenKey));
  }

  @override
  Future<void> clearToken() async {
    await sharedPreferences.remove(cachedTokenKey);
    await sharedPreferences.remove(cachedUserKey);
  }

  @override
  Future<User?> getCachedUser() async {
    final userString = sharedPreferences.getString(cachedUserKey);
    if (userString != null) {
      final userMap = json.decode(userString);
      return UserModel.fromJson(userMap);
    }
    return null;
  }

  @override
  Future<void> cacheUser(User user) async {
    final userModel = user as UserModel;
    final userString = json.encode(userModel.toJson());
    await sharedPreferences.setString(cachedUserKey, userString);
  }
}
