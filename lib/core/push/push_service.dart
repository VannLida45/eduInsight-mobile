import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Runs in a background isolate when a push arrives while the app is in the
/// background or terminated. Messages with a `notification` payload are shown
/// by the OS itself, so there is nothing to do beyond starting Firebase.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

/// Firebase Cloud Messaging for the app.
///
/// - [init] starts Firebase once at app start. If Firebase is not configured
///   (see `firebase_options.dart`) push is disabled and every other method
///   becomes a no-op.
/// - [registerDevice] asks for permission and sends the FCM token to the
///   backend (`POST /me/devices`). Call it once the user is signed in.
/// - [unregisterDevice] removes the token (`DELETE /me/devices`) on sign out.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  final ApiClient _api = ApiClient.instance;
  bool _ready = false;
  bool _signedIn = false;
  String? _registeredToken;
  bool _pendingOpenAlerts = false;
  StreamSubscription<String>? _tokenRefreshSub;

  final _foreground = StreamController<RemoteMessage>.broadcast();
  final _openAlerts = StreamController<void>.broadcast();

  /// Pushes that arrive while the app is open (the OS does not show them).
  Stream<RemoteMessage> get onForegroundMessage => _foreground.stream;

  /// Fires when the user taps a push while the app is running.
  Stream<void> get onOpenAlerts => _openAlerts.stream;

  bool get isAvailable => _ready;

  Future<void> init() async {
    if (_ready) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      debugPrint('PushService: Firebase unavailable, push disabled ($e)');
      return;
    }
    _ready = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    FirebaseMessaging.onMessage.listen(_foreground.add);
    FirebaseMessaging.onMessageOpenedApp.listen((_) {
      _pendingOpenAlerts = true;
      _openAlerts.add(null);
    });

    // App launched from a terminated state by tapping a push.
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _pendingOpenAlerts = true;
  }

  /// True once if the app was opened from a push and the Alerts tab should
  /// be shown. Reading it clears it.
  bool consumePendingOpenAlerts() {
    final pending = _pendingOpenAlerts;
    _pendingOpenAlerts = false;
    return pending;
  }

  Future<void> registerDevice() async {
    _signedIn = true;
    if (!_ready) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // FCM needs the APNs token first; it is null on simulators without
        // push support and right after launch, so give it a moment.
        String? apns;
        for (var i = 0; i < 5 && apns == null; i++) {
          apns = await messaging.getAPNSToken();
          if (apns == null) {
            await Future<void>.delayed(const Duration(seconds: 1));
          }
        }
        if (apns == null) {
          debugPrint('PushService: no APNs token, skipping registration');
          return;
        }
      }

      // The backend stores a classic FCM registration token (`fcmToken`),
      // so keep using the token API rather than register()/onRegistered,
      // which hands out Firebase Installation IDs instead.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _sendToken(token);

      // ignore: deprecated_member_use
      _tokenRefreshSub ??= messaging.onTokenRefresh.listen((t) {
        if (_signedIn) _sendToken(t);
      });
    } catch (e) {
      debugPrint('PushService: registration failed ($e)');
    }
  }

  Future<void> unregisterDevice() async {
    _signedIn = false;
    final token = _registeredToken;
    _registeredToken = null;
    if (!_ready || token == null) return;
    try {
      await _api
          .delete(
            ApiEndpoints.meDevices,
            queryParameters: {'fcmToken': token},
          )
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('PushService: unregister failed ($e)');
    }
  }

  Future<void> _sendToken(String token) async {
    if (token == _registeredToken) return;
    await _api.post<dynamic>(
      ApiEndpoints.meDevices,
      data: {'fcmToken': token, 'platform': platformName},
    );
    _registeredToken = token;
    debugPrint('PushService: device registered with backend');
  }

  /// Platform value the backend expects: ANDROID, IOS or WEB.
  @visibleForTesting
  static String get platformName {
    if (kIsWeb) return 'WEB';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
  }
}
