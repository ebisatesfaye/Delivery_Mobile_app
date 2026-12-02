import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  static const int _port = 3001;
  static const String _envApiUrl = String.fromEnvironment('API_URL');

  String get baseUrl {
    if (_envApiUrl.isNotEmpty) {
      return _envApiUrl;
    }
    if (kIsWeb) {
      return 'http://localhost:$_port';
    }
    try {
      if (Platform.isAndroid) {
        // Hotspot gateway IP for physical Android device; pass --dart-define=API_URL=http://127.0.0.1:3001 with adb reverse.
        // return 'http://10.42.0.1:$_port';
        return 'https://delivery-mobile-app.onrender.com/';
  
      }
      if (Platform.isIOS) {
        return 'http://127.0.0.1:$_port';
      }
    } catch (_) {}
    return 'http://localhost:$_port';
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<Map<String, String>> _getHeaders({
    bool authenticated = true,
    String? tokenOverride,
  }) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated) {
      final token = tokenOverride ?? await _getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> get(String path, {bool authenticated = true}) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _getHeaders(authenticated: authenticated);
    return http.get(url, headers: headers);
  }

  Future<http.Response> post(
    String path,
    Map<String, dynamic> body, {
    bool authenticated = true,
    String? token,
  }) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _getHeaders(
      authenticated: authenticated,
      tokenOverride: token,
    );
    return http.post(url, headers: headers, body: jsonEncode(body));
  }

  Future<http.Response> patch(String path, Map<String, dynamic> body, {bool authenticated = true}) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _getHeaders(authenticated: authenticated);
    return http.patch(url, headers: headers, body: jsonEncode(body));
  }

  Future<http.Response> delete(String path, {bool authenticated = true}) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _getHeaders(authenticated: authenticated);
    return http.delete(url, headers: headers);
  }
}
