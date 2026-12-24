import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_demo/components/playground_console.dart';
import 'package:flutter_demo/firebase/insider_push_bridge.dart';

import 'insider_channel_stub.dart';

const MethodChannel _messaging =
    MethodChannel('plugins.flutter.io/firebase_messaging');

/// Delivers a foreground message the way the native messaging plugin does.
Future<void> _emitForegroundMessage(Map<String, String> data) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      _messaging.name,
      _messaging.codec.encodeMethodCall(MethodCall(
          'Messaging#onMessage', <String, Object?>{'data': data})),
      (_) {},
    );

Future<void> _emitTokenRefresh(String token) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      _messaging.name,
      _messaging.codec
          .encodeMethodCall(MethodCall('Messaging#onTokenRefresh', token)),
      (_) {},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InsiderChannelStub insider;
  late List<String> messagingCalls;
  Object? Function(MethodCall call) answer = (_) => null;

  setUp(() {
    PlaygroundLog.instance.clear();
    insider = InsiderChannelStub()..install();
    messagingCalls = <String>[];
    answer = (_) => null;
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_messaging, (MethodCall call) async {
      messagingCalls.add(call.method);
      return answer(call);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_messaging, null));
  });

  // The listeners are wired once per process, so this is a single test.
  test('forwards Insider pushes to the SDK while Firebase is not configured',
      () async {
    expect(await initFirebaseMessaging(), isFalse);
    await pumpEventQueue();
    expect(messagingCalls, contains('Messaging#startBackgroundIsolate'));

    await _emitForegroundMessage(<String, String>{'source': 'Other'});
    await pumpEventQueue();
    expect(insider.methods, isEmpty);

    await _emitForegroundMessage(<String, String>{'source': 'Insider'});
    await pumpEventQueue();
    expect(insider.methods, <String>['handleNotification']);
  });

  test('the background handler forwards an Insider push', () async {
    await firebaseMessagingBackgroundHandler(
        const RemoteMessage(data: <String, dynamic>{'source': 'Insider'}));

    expect(insider.methods, <String>['handleNotification']);
  });

  test('the background handler forwards an Insider push when Firebase fails',
      () async {
    final FirebaseOptions placeholder = firebaseOptions;
    addTearDown(() => firebaseOptions = placeholder);
    firebaseOptions = const FirebaseOptions(
        apiKey: 'key', appId: 'app', messagingSenderId: '1', projectId: 'demo');

    // Firebase has no native side here, so initializeApp throws.
    await expectLater(
        () => firebaseMessagingBackgroundHandler(
            const RemoteMessage(data: <String, dynamic>{'source': 'Insider'})),
        prints(startsWith('[FCM][background] Firebase initialization failed')));

    expect(insider.methods, <String>['handleNotification']);
  });

  // The token is logged once per process, so the iOS flow is a single test:
  // Firebase replaces its token during the wait, APNs answers after two
  // minutes, and Firebase reports the same token again.
  testWidgets('keeps waiting for a late APNs token and logs the FCM token once',
      (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      setupFirebaseCoreMocks();
      await Firebase.initializeApp();
      answer = (MethodCall call) => call.method == 'Messaging#getAPNSToken'
          ? <String, String?>{'token': null}
          : null;

      logFcmToken();
      logFcmToken();
      await tester.pump(const Duration(seconds: 1));
      expect(PlaygroundLog.instance.lines, isEmpty);
      await _emitTokenRefresh('refreshed-token');
      await tester.pump();
      expect(PlaygroundLog.instance.lines,
          <String>['[FCM][token]: refreshed-token']);
      for (int i = 0; i < 120; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(PlaygroundLog.instance.lines.last,
          '[FCM][token]: APNs token not received yet');
      expect(messagingCalls, isNot(contains('Messaging#getToken')));

      answer = (MethodCall call) => <String, String?>{'token': 'late-token'};
      await tester.pump(const Duration(seconds: 1));
      expect(PlaygroundLog.instance.lines.last, '[FCM][token]: late-token');
      for (int i = 0; i < 2; i++) {
        await _emitTokenRefresh('late-token');
        await tester.pump();
      }
      expect(PlaygroundLog.instance.lines.last, '[FCM][token]: late-token');
      expect(PlaygroundLog.instance.lines, hasLength(3));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
