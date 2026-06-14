import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000';
    }
    // Check if running on Android Emulator
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:3000';
      }
    } catch (e) {
      // In case Platform is not supported (web/etc.)
    }
    return 'http://localhost:3000';
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<Map<String, String>> _getHeaders({bool authenticated = true}) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated) {
      final token = await _getToken();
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

  Future<http.Response> post(String path, Map<String, dynamic> body, {bool authenticated = true}) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _getHeaders(authenticated: authenticated);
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
