import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';
import 'api_config.dart';

class AuthService extends ChangeNotifier {
  static const _tokenKey = 'auth.token';
  static const _userKey = 'auth.user';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  SharedPreferences? _preferences;
  String? _token;
  AuthUser? _user;

  String? get token => _token;
  AuthUser? get user => _user;
  bool get isAuthenticated => _token != null && _user != null;

  Future<void> initialize() async {
    _preferences = await SharedPreferences.getInstance();
    _token = _preferences!.getString(_tokenKey);
    final userJson = _preferences!.getString(_userKey);
    if (_token == null || userJson == null) {
      await logout();
      return;
    }

    try {
      _user = AuthUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
    } on FormatException {
      await logout();
    } on TypeError {
      await logout();
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'email': email.trim(), 'password': password},
    );
    await _saveSession(response.data!);
  }

  Future<void> register({
    required String fullName,
    required String companyName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/register',
      data: {
        'fullName': fullName.trim(),
        'companyName': companyName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
      },
    );
    await _saveSession(response.data!);
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    _preferences = preferences;
    await preferences.remove(_tokenKey);
    await preferences.remove(_userKey);
    notifyListeners();
  }

  Future<void> updateUser(AuthUser user) async {
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    _preferences = preferences;
    await preferences.setString(_userKey, jsonEncode(user.toJson()));
    _user = user;
    notifyListeners();
  }

  Future<void> _saveSession(Map<String, dynamic> response) async {
    final token = response['token'] as String;
    final user = AuthUser.fromJson(response['user'] as Map<String, dynamic>);
    final preferences = _preferences ?? await SharedPreferences.getInstance();
    _preferences = preferences;
    await preferences.setString(_tokenKey, token);
    await preferences.setString(_userKey, jsonEncode(user.toJson()));
    _token = token;
    _user = user;
    notifyListeners();
  }
}
