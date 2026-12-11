import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Push notifications (Firebase Cloud Messaging).
///
/// - [init] once in `main()` (Firebase setup).
/// - [registerDevice] after the user is signed in: asks permission, gets the
///   FCM token and sends it to the backend (`POST /me/devices`).
/// - [unregisterDevice] before signing out (`DELETE /me/devices`), so the next
///   user on this phone doesn't get the previous user's notifications.
///
/// Every push from the backend carries `data`:
/// `notificationId`, `category`, `subType`, `relatedType`, `relatedId`.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  bool _ready = false;
  String? _token;
  StreamSubscription<String>? _tokenRefreshSub;

  final _foreground = StreamController<RemoteMessage>.broadcast();
  final _opened = StreamController<RemoteMessage>.broadcast();

  /// A push arrived while the app is open (Android shows no banner then).
  Stream<RemoteMessage> get onForegroundMessage => _foreground.stream;

  /// The user tapped a notification (app was in background or closed).
  Stream<RemoteMessage> get onNotificationOpened => _opened.stream;

  /// Tapped notification that launched the app from a closed state.
  RemoteMessage? initialMessage;

  Future<void> init() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onMessage.listen(_foreground.add);
      FirebaseMessaging.onMessageOpenedApp.listen(_opened.add);
      initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      _ready = true;
    } catch (e) {
      // e.g. iOS without GoogleService-Info.plist yet: the app still works, just no push.
      debugPrint('Push disabled: $e');
    }
  }

  Future<void> registerDevice() async {
    if (!_ready) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await messaging.getToken();
      if (token != null) await _sendToken(token);

      _tokenRefreshSub ??= messaging.onTokenRefresh.listen((t) {
        _sendToken(
          t,
        ).catchError((Object e) => debugPrint('Push token refresh failed: $e'));
      });
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  Future<void> unregisterDevice() async {
    if (!_ready) return;
    try {
      final token = _token ?? await FirebaseMessaging.instance.getToken();
      await _tokenRefreshSub?.cancel();
      _tokenRefreshSub = null;
      if (token != null) {
        await ApiClient.instance.delete(
          ApiEndpoints.meDevices,
          queryParameters: {'fcmToken': token},
        );
      }
      _token = null;
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }

  Future<void> _sendToken(String token) async {
    await ApiClient.instance.post<dynamic>(
      ApiEndpoints.meDevices,
      data: {'fcmToken': token, 'platform': Platform.isIOS ? 'IOS' : 'ANDROID'},
    );
    _token = token;
  }
}
