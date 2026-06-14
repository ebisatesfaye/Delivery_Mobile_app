import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_client.dart';
import '../../core/socket_client.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final String? token;
  final Map<String, dynamic>? user;
  final String? errorMessage;

  AuthState({
    required this.status,
    this.token,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? token,
    Map<String, dynamic>? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      token: token ?? this.token,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _api = ApiClient();

  AuthNotifier() : super(AuthState(status: AuthStatus.initial)) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final cachedUser = prefs.getString('auth_user');

      if (token != null && cachedUser != null) {
        // Double check token validity with /me
        final response = await _api.get('/api/auth/me');
        if (response.statusCode == 200) {
          final userData = jsonDecode(response.body);
          state = AuthState(
            status: AuthStatus.authenticated,
            token: token,
            user: userData,
          );
          // Connect real-time socket and join user room
          SocketClient().joinUserRoom(userData['id']);
          return;
        }
      }
      
      // If verification failed or no token
      await _clearSession();
      state = AuthState(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Connection failed. Please sign in.',
      );
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final response = await _api.post('/api/auth/login', {
        'email': email,
        'password': password,
      }, authenticated: false);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final token = body['token'];
        final userData = body['user'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('auth_user', jsonEncode(userData));

        state = AuthState(
          status: AuthStatus.authenticated,
          token: token,
          user: userData,
        );

        SocketClient().joinUserRoom(userData['id']);
        return true;
      } else {
        final err = jsonDecode(response.body)['error'] ?? 'Invalid credentials';
        state = AuthState(status: AuthStatus.unauthenticated, errorMessage: err);
        return false;
      }
    } catch (e) {
      state = AuthState(status: AuthStatus.unauthenticated, errorMessage: 'Network connection error');
      return false;
    }
  }

  Future<bool> register(String name, String email, String phone, String password) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final response = await _api.post('/api/auth/register', {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'role': 'CUSTOMER',
      }, authenticated: false);

      if (response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final token = body['token'];
        final userData = body['user'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('auth_user', jsonEncode(userData));

        state = AuthState(
          status: AuthStatus.authenticated,
          token: token,
          user: userData,
        );

        SocketClient().joinUserRoom(userData['id']);
        return true;
      } else {
        final err = jsonDecode(response.body)['error'] ?? 'Registration failed';
        state = AuthState(status: AuthStatus.unauthenticated, errorMessage: err);
        return false;
      }
    } catch (e) {
      state = AuthState(status: AuthStatus.unauthenticated, errorMessage: 'Network connection error');
      return false;
    }
  }

  Future<void> logout() async {
    await _clearSession();
    SocketClient().disconnect();
    state = AuthState(status: AuthStatus.unauthenticated);
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_user');
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
