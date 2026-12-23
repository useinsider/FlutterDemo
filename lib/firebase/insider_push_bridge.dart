import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter_insider/flutter_insider.dart';

import 'package:flutter_demo/components/playground_console.dart';

import '../firebase_options.dart';

/// Routes Firebase Cloud Messaging traffic so that Insider pushes reach the
/// Insider SDK and every other message stays with the app.
///
/// The Insider native SDKs register their own messaging handlers; this bridge
/// covers the case where `firebase_messaging` receives the message first.

bool _isInsiderMessage(RemoteMessage message) =>
    message.data['source'] == 'Insider';

// Firebase raises a native exception on the placeholder's empty options; Dart cannot catch it.
bool _firebaseConfigured() {
  final options = DefaultFirebaseOptions.currentPlatform;
  return options.appId.isNotEmpty && options.apiKey.isNotEmpty;
}

/// Runs in its own isolate when a message arrives while the app is in the
/// background or terminated, so Firebase has to be initialized again here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (_firebaseConfigured()) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    } catch (error) {
      print('[FCM][background] Firebase initialization failed: $error');
    }
  }
  await routeMessage(message, origin: 'background');
}

Future<void> routeMessage(RemoteMessage message,
    {required String origin}) async {
  if (_isInsiderMessage(message)) {
    await FlutterInsider.Instance
        .handleNotification(<String, dynamic>{'data': message.data});
    return;
  }
  print('[FCM][$origin]: ${message.data}');
}

bool _listening = false;

/// Wires the message listeners and, when it is configured, initializes Firebase.
///
/// The listeners do not need an initialized Firebase app, so Insider pushes
/// reach the SDK even while the placeholder `firebase_options.dart` is in
/// place. Returns whether Firebase itself is available.
Future<bool> initFirebaseMessaging() async {
  if (!_listening) {
    _listening = true;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    FirebaseMessaging.onMessage
        .listen((message) => routeMessage(message, origin: 'foreground'));
    FirebaseMessaging.onMessageOpenedApp
        .listen((message) => logInsider('[FCM][opened]: ${message.data}'));
  }
  if (!_firebaseConfigured()) {
    print('[FCM] Firebase not configured, run flutterfire configure; Insider pushes still work');
    return false;
  }
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (error) {
    print('[FCM] Firebase initialization failed: $error');
    return false;
  }
  return true;
}

Future<void>? _fcmTokenLog;

/// Logs the FCM token once per run, and again whenever Firebase replaces it.
Future<void> logFcmToken() async {
  if (Firebase.apps.isEmpty) return;
  await (_fcmTokenLog ??= _logFcmToken());
}

Future<void> _logFcmToken() async {
  final messaging = FirebaseMessaging.instance;
  String? last;
  // Android reports the first token through both getToken and onTokenRefresh.
  void log(String? token) {
    if (token != null && token == last) return;
    last = token;
    logInsider('[FCM][token]: $token');
  }

  messaging.onTokenRefresh.listen(log);
  try {
    // On iOS getToken throws apns-token-not-set until APNs has delivered the device token.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      for (var i = 0; i < 120 && await messaging.getAPNSToken() == null; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        await messaging.getAPNSToken() == null) {
      logInsider('[FCM][token]: APNs token not received yet');
    } else {
      log(await messaging.getToken());
    }
  } catch (error) {
    logInsider('[FCM][token]: $error');
  }
}
