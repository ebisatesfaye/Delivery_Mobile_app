import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_client.dart';
import '../../core/fcm_service.dart';
import '../../core/socket_client.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final String? token;
  final Map<String, dynamic>? user;
  final String? errorMessage;
  // True when OTP was verified but user has not yet set their name.
  final bool isNewUser;

  AuthState({
    required this.status,
    this.token,
    this.user,
    this.errorMessage,
    this.isNewUser = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? token,
    Map<String, dynamic>? user,
    String? errorMessage,
    bool clearError = false,
    bool? isNewUser,
  }) {
    return AuthState(
      status: status ?? this.status,
      token: token ?? this.token,
      user: user ?? this.user,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isNewUser: isNewUser ?? this.isNewUser,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _api = ApiClient();

  AuthNotifier() : super(AuthState(status: AuthStatus.initial)) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    state = state.copyWith(status: AuthStatus.initial, clearError: true);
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
          SocketClient().joinUserRoom(userData['id']);
          FcmService().registerTokenWithBackend(authToken: token).ignore();
          return;
        }
      }

      await _clearSession();
      state = AuthState(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Connection failed. Please sign in.',
      );
    }
  }

  Future<bool> requestOtp(String phone) async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final fcm = FcmService();
      await fcm.initialize();
      final fcmToken = await fcm.ensureToken();

      final response = await _api.post('/api/auth/request-otp', {
        'phone': phone,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        'platform': fcm.platformLabel,
      }, authenticated: false);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        // Existing registered user — server sends back token directly
        if (body['alreadyRegistered'] == true) {
          final token = body['token'];
          final userData = body['user'] as Map<String, dynamic>;

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token);
          await prefs.setString('auth_user', jsonEncode(userData));

          state = AuthState(
            status: AuthStatus.authenticated,
            token: token,
            user: userData,
          );
          SocketClient().joinUserRoom(userData['id']);
          FcmService().registerTokenWithBackend(authToken: token).ignore();
          // Return false so login screen does NOT show the OTP step
          return false;
        }

        // New / incomplete user — show OTP entry
        state = AuthState(status: AuthStatus.unauthenticated);
        return true;
      }

      final err = jsonDecode(response.body)['error'] ?? 'Could not send OTP';
      state = AuthState(status: AuthStatus.unauthenticated, errorMessage: err);
      return false;
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Network connection error',
      );
      return false;
    }
  }

  Future<bool> verifyOtp(String phone, String otp) async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final fcm = FcmService();
      final fcmToken = fcm.currentToken;

      final response = await _api.post('/api/auth/verify-otp', {
        'phone': phone,
        'otp': otp,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        'platform': fcm.platformLabel,
      }, authenticated: false);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final token = body['token'] as String;
        final userData = body['user'] as Map<String, dynamic>;
        final isNewCustomer = body['isNewCustomer'] == true;

        if (isNewCustomer) {
          // Hold token/user in state but don't persist yet — wait for name entry
          state = AuthState(
            status: AuthStatus.unauthenticated,
            token: token,
            user: userData,
            isNewUser: true,
          );
          FcmService().registerTokenWithBackend(authToken: token).ignore();
        } else {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token);
          await prefs.setString('auth_user', jsonEncode(userData));

          state = AuthState(
            status: AuthStatus.authenticated,
            token: token,
            user: userData,
          );
          SocketClient().joinUserRoom(userData['id']);
          FcmService().registerTokenWithBackend(authToken: token).ignore();
        }
        return true;
      } else {
        final err = jsonDecode(response.body)['error'] ?? 'Verification failed';
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: err,
        );
        return false;
      }
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Network connection error',
      );
      return false;
    }
  }

  /// Called after OTP verification when `isNewUser == true`.
  /// Sends the chosen name to the server and completes authentication.
  Future<bool> completeRegistration(String name) async {
    final token = state.token;
    if (token == null || token.isEmpty) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Session expired. Please verify your phone again.',
        isNewUser: false,
      );
      return false;
    }

    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final response = await _api.post(
        '/api/auth/update-name',
        {'name': name},
        token: token,
      );

      if (response.statusCode == 200) {
        final updatedUser = jsonDecode(response.body) as Map<String, dynamic>;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('auth_user', jsonEncode(updatedUser));

        state = AuthState(
          status: AuthStatus.authenticated,
          token: token,
          user: updatedUser,
        );
        SocketClient().joinUserRoom(updatedUser['id']);
        FcmService().registerTokenWithBackend(authToken: token).ignore();
        return true;
      }

      final err = jsonDecode(response.body)['error'] ?? 'Could not save name';
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: err,
        isNewUser: true,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Network connection error',
        isNewUser: true,
      );
      return false;
    }
  }

  Future<void> logout() async {
    await FcmService().unregisterTokenFromBackend();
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
