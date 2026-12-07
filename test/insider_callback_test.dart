import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_demo/components/playground_console.dart';
import 'package:flutter_demo/insider/reinit.dart';
import 'package:flutter_demo/main.dart';
import 'package:flutter_insider/enum/InsiderCallbackAction.dart';

import 'insider_channel_stub.dart';

void main() {
  setUp(PlaygroundLog.instance.clear);

  group('handleInsiderCallback', () {
    final Map<int, String> tags = <int, String>{
      InsiderCallbackAction.NOTIFICATION_OPEN: 'NOTIFICATION_OPEN',
      InsiderCallbackAction.INAPP_BUTTON_CLICK: 'INAPP_BUTTON_CLICK',
      InsiderCallbackAction.TEMP_STORE_PURCHASE: 'TEMP_STORE_PURCHASE',
      InsiderCallbackAction.TEMP_STORE_ADDED_TO_CART:
          'TEMP_STORE_ADDED_TO_CART',
      InsiderCallbackAction.TEMP_STORE_CUSTOM_ACTION:
          'TEMP_STORE_CUSTOM_ACTION',
      InsiderCallbackAction.INAPP_SEEN: 'INAPP_SEEN',
      InsiderCallbackAction.SESSION_STARTED: 'SESSION_STARTED',
    };

    tags.forEach((int type, String tag) {
      test('logs type $type under [INSIDER][$tag] with its data', () {
        handleInsiderCallback(type, <String, dynamic>{'key': 'value'});

        expect(PlaygroundLog.instance.lines,
            <String>['[INSIDER][$tag]: {key: value}']);
      });
    });

    test('logs SESSION_STARTED with the empty map the SDK sends', () {
      handleInsiderCallback(
          InsiderCallbackAction.SESSION_STARTED, <String, dynamic>{});

      expect(PlaygroundLog.instance.lines,
          <String>['[INSIDER][SESSION_STARTED]: {}']);
    });

    test('logs the type and data of an unknown callback', () {
      handleInsiderCallback(99, <String, dynamic>{'key': 'value'});

      expect(PlaygroundLog.instance.lines, <String>[
        '[INSIDER][InsiderCallbackAction]: Unregistered Action! type: 99, data: {key: value}'
      ]);
    });
  });

  group('Reinit', () {
    late InsiderChannelStub stub;

    setUp(() {
      stub = InsiderChannelStub()..install();
    });

    Future<void> pumpReinit(WidgetTester tester) async {
      await tester
          .pumpWidget(const MaterialApp(home: Scaffold(body: Reinit())));
    }

    testWidgets('reinitialises the SDK with the typed partner name',
        (WidgetTester tester) async {
      await pumpReinit(tester);

      await tester.enterText(find.byType(TextField), ' qaautomation1 ');
      await tester.tap(find.text('Reinit with partner name'));
      await tester.pumpAndSettle();

      expect(stub.methods, <String>['reinitWithPartnerName']);
      expect(stub.calls.single.arguments,
          <String, dynamic>{'newPartnerName': 'qaautomation1'});
      expect(PlaygroundLog.instance.lines,
          <String>['[INSIDER][reinitWithPartnerName]: qaautomation1']);
    });

    testWidgets('does not call the SDK without a partner name',
        (WidgetTester tester) async {
      await pumpReinit(tester);

      await tester.tap(find.text('Reinit with partner name'));
      await tester.pumpAndSettle();

      expect(stub.methods, isEmpty);
      expect(PlaygroundLog.instance.lines,
          <String>['[INSIDER][reinitWithPartnerName]: Partner name is empty.']);
    });
  });
}
