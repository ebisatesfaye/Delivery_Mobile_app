import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

class OtpNotificationPayload {
  final String code;
  final String? phone;
  final String? title;
  final String? body;

  const OtpNotificationPayload({
    required this.code,
    this.phone,
    this.title,
    this.body,
  });
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    dev.log(
      'Background FCM message received: ${message.messageId} data=${message.data}',
    );
  } catch (e) {
    dev.log('Background FCM init skipped/failed: $e');
  }
}

class FcmService {
  static final FcmService _instance = FcmService._internal();
  factory FcmService() => _instance;
  FcmService._internal();

  static const String _otpChannelId = 'yeroo_otp_channel';
  static const String _otpChannelName = 'Verification & Delivery Alerts';
  static const String _cachedTokenKey = 'cached_fcm_token';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final StreamController<OtpNotificationPayload> _otpController =
      StreamController<OtpNotificationPayload>.broadcast();
  final StreamController<AuthorizationStatus> _permissionController =
      StreamController<AuthorizationStatus>.broadcast();

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundMsgSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  bool _initialized = false;
  bool _firebaseReady = false;
  String? _currentToken;
  AuthorizationStatus _permissionStatus = AuthorizationStatus.notDetermined;
  OtpNotificationPayload? _pendingOtp;

  Stream<OtpNotificationPayload> get otpStream => _otpController.stream;
  Stream<AuthorizationStatus> get permissionStream =>
      _permissionController.stream;

  bool get isFirebaseReady => _firebaseReady;
  String? get currentToken => _currentToken;
  AuthorizationStatus get permissionStatus => _permissionStatus;

  bool get isPermissionGranted =>
      _permissionStatus == AuthorizationStatus.authorized ||
      _permissionStatus == AuthorizationStatus.provisional;

  String get platformLabel {
    if (kIsWeb) return 'WEB';
    try {
      if (Platform.isIOS) return 'IOS';
      if (Platform.isAndroid) return 'ANDROID';
    } catch (_) {}
    return 'ANDROID';
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (kIsWeb) return;
    bool isMobile = false;
    try {
      isMobile = Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return;
    }
    if (!isMobile) return;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (e) {
      _firebaseReady = false;
      dev.log(
        'Firebase initialization skipped (add google-services.json / GoogleService-Info.plist to enable FCM): $e',
      );
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _initLocalNotifications();
    await requestPermissions();
    await _loadAndRegisterInitialToken();

    try {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      dev.log('Could not set iOS foreground presentation options: $e');
    }

    // ignore: deprecated_member_use
    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen(
      (newToken) async {
        dev.log('FCM token refreshed');
        await _cacheToken(newToken);
        await registerTokenWithBackend(tokenOverride: newToken);
      },
      onError: (Object err) {
        dev.log('FCM token refresh stream error: $err');
      },
    );

    _foregroundMsgSub = FirebaseMessaging.onMessage.listen(
      (message) async {
        await _handleIncomingMessage(message, showForegroundBanner: true);
      },
      onError: (Object err) {
        dev.log('FCM foreground message error: $err');
      },
    );

    _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) async {
        await _handleIncomingMessage(message, showForegroundBanner: false);
      },
      onError: (Object err) {
        dev.log('FCM onMessageOpenedApp error: $err');
      },
    );

    try {
      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        await _handleIncomingMessage(
          initialMessage,
          showForegroundBanner: false,
        );
      }
    } catch (e) {
      dev.log('FCM getInitialMessage check failed: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      await _localNotifications.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          if (response.payload != null && response.payload!.isNotEmpty) {
            try {
              final decoded = jsonDecode(response.payload!);
              if (decoded is Map<String, dynamic>) {
                _emitOtpIfPresent(decoded, null, null);
              }
            } catch (_) {}
          }
        },
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _otpChannelId,
            _otpChannelName,
            description:
                'Delivers verification codes and active Yeroo Delivery updates.',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
      }
    } catch (e) {
      dev.log('Local notifications initialization warning: $e');
    }
  }

  Future<AuthorizationStatus> requestPermissions() async {
    if (!_firebaseReady) {
      return _permissionStatus;
    }

    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      _permissionStatus = settings.authorizationStatus;

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final granted = await androidPlugin.requestNotificationsPermission();
        if (granted == false &&
            _permissionStatus == AuthorizationStatus.notDetermined) {
          _permissionStatus = AuthorizationStatus.denied;
        }
      }

      _permissionController.add(_permissionStatus);
      return _permissionStatus;
    } catch (e) {
      dev.log('Notification permission request failed: $e');
      return _permissionStatus;
    }
  }

  Future<String?> ensureToken() async {
    if (!_firebaseReady) {
      await initialize();
    }
    if (!_firebaseReady) return null;
    if (_currentToken != null && _currentToken!.isNotEmpty) {
      return _currentToken;
    }
    return _loadAndRegisterInitialToken();
  }

  Future<String?> _loadAndRegisterInitialToken() async {
    if (!_firebaseReady) return null;
    try {
      // firebase-admin requires the FCM registration token returned by getToken().
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty) {
        await _cacheToken(token.trim());
        await registerTokenWithBackend(tokenOverride: token.trim());
        return _currentToken;
      }
    } catch (e) {
      dev.log('Unable to fetch FCM token: $e');
    }
    return _currentToken;
  }

  Future<void> _cacheToken(String token) async {
    _currentToken = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachedTokenKey, token);
    } catch (_) {}
  }

  Future<void> registerTokenWithBackend({
    String? tokenOverride,
    String? authToken,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jwt = authToken ?? prefs.getString('auth_token');
      if (jwt == null || jwt.isEmpty) {
        // User is not logged in yet; requestOtp will pass the token directly.
        return;
      }

      final resolvedToken =
          tokenOverride ?? _currentToken ?? prefs.getString(_cachedTokenKey);
      if (resolvedToken == null || resolvedToken.isEmpty) {
        return;
      }

      final response = await ApiClient().post(
        '/api/notifications/fcm-token',
        {
          'token': resolvedToken,
          'platform': platformLabel,
        },
        token: jwt,
      );

      if (response.statusCode != 200) {
        dev.log(
          'Backend FCM token registration returned ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      dev.log('Backend FCM token registration failed safely: $e');
    }
  }

  Future<void> unregisterTokenFromBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jwt = prefs.getString('auth_token');
      final resolvedToken = _currentToken ?? prefs.getString(_cachedTokenKey);
      if (jwt == null ||
          jwt.isEmpty ||
          resolvedToken == null ||
          resolvedToken.isEmpty) {
        return;
      }

      final encoded = Uri.encodeQueryComponent(resolvedToken);
      await ApiClient().delete('/api/notifications/fcm-token?token=$encoded');
    } catch (_) {}
  }

  OtpNotificationPayload? consumePendingOtp({String? phone}) {
    final pending = _pendingOtp;
    if (pending == null) return null;
    if (phone != null &&
        pending.phone != null &&
        !_phonesLooselyMatch(phone, pending.phone!)) {
      return null;
    }
    _pendingOtp = null;
    return pending;
  }

  bool _phonesLooselyMatch(String a, String b) {
    final da = a.replaceAll(RegExp(r'\D'), '');
    final db = b.replaceAll(RegExp(r'\D'), '');
    if (da.isEmpty || db.isEmpty) return true;
    return da == db || da.endsWith(db) || db.endsWith(da);
  }

  Future<void> _handleIncomingMessage(
    RemoteMessage message, {
    required bool showForegroundBanner,
  }) async {
    final title = message.notification?.title ?? 'Yeroo Delivery';
    final body = message.notification?.body ?? '';

    _emitOtpIfPresent(message.data, title, body);

    if (showForegroundBanner && (title.isNotEmpty || body.isNotEmpty)) {
      try {
        await _localNotifications.show(
          id: message.hashCode & 0x7fffffff,
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _otpChannelId,
              _otpChannelName,
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          payload: jsonEncode(message.data),
        );
      } catch (e) {
        dev.log('Foreground local notification display warning: $e');
      }
    }
  }

  void _emitOtpIfPresent(
    Map<String, dynamic> data,
    String? title,
    String? body,
  ) {
    final type = data['type']?.toString();
    final otp = data['otp']?.toString().trim();
    if (type == 'OTP_VERIFICATION' && otp != null && otp.isNotEmpty) {
      final payload = OtpNotificationPayload(
        code: otp,
        phone: data['phone']?.toString(),
        title: title,
        body: body,
      );
      _pendingOtp = payload;
      _otpController.add(payload);
    }
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _foregroundMsgSub?.cancel();
    _openedAppSub?.cancel();
    _otpController.close();
    _permissionController.close();
  }
}
