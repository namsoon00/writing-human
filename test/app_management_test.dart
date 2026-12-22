import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/app_management.dart';
import 'package:writing_human/data/library_controller.dart';
import 'package:writing_human/main.dart';
import 'package:writing_human/ui/tools_screen.dart';

import 'widget_test.dart' show MemoryStore, blankBookLibrary;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('writing_human/app_management');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'App management shows an update and protects pending records',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var starts = 0;
      var alertWrites = <bool>[];
      var readyToInstall = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'info':
            return {
              'version': '1.0.0',
              'build': '2',
              'storeName': 'Google Play',
              'nativeCheck': true,
              'alerts': true,
            };
          case 'checkUpdate':
            return 'available';
          case 'setAlerts':
            alertWrites.add(call.arguments as bool);
            return null;
          case 'startUpdate':
            starts++;
            return 'started';
          default:
            throw MissingPluginException();
        }
      });
      final management = AppManagement(channel: channel);
      final store = MemoryStore();
      final controller = LibraryController(store, store.data);
      addTearDown(management.dispose);
      addTearDown(controller.dispose);
      await management.refreshOnResume();
      expect(management.showAlert, isTrue);
      expect(starts, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LibrarySettings(
              controller: controller,
              onArchive: () {},
              appManagement: management,
              beforeAppUpdate: () async => readyToInstall,
            ),
          ),
        ),
      );
      final scrollable = find.descendant(
        of: find.byKey(const ValueKey('library-settings-list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('앱 관리'),
        180,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('1.0.0 (2)'), findsOneWidget);
      await tester.ensureVisible(find.text('업데이트 설치'));
      await tester.tap(find.text('업데이트 설치'));
      await tester.pumpAndSettle();
      expect(starts, 0);
      expect(find.text('기록을 먼저 저장한 뒤 업데이트해 주세요.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      readyToInstall = true;
      await tester.tap(find.text('업데이트 설치'));
      await tester.pumpAndSettle();
      expect(starts, 1);
      await tester.ensureVisible(find.text('새 버전 알림'));
      await tester.tap(find.text('새 버전 알림'));
      await tester.pumpAndSettle();
      expect(alertWrites, [false]);
      expect(management.showAlert, isFalse);
      expect(find.text('업데이트 설치'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'The bookshelf signals an update and keeps settings open during the store handoff',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final handoff = Completer<String>();
      var starts = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'info') {
          return {
            'version': '1.0.0',
            'build': '2',
            'storeName': 'Google Play',
            'nativeCheck': true,
            'alerts': true,
          };
        }
        if (call.method == 'checkUpdate') return 'available';
        if (call.method == 'startUpdate') {
          starts++;
          return handoff.future;
        }
        throw MissingPluginException();
      });
      final store = MemoryStore()..data = blankBookLibrary;
      await tester.pumpWidget(WritingHumanApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-bookshelf')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('설정 · 업데이트 가능'));
      await tester.pumpAndSettle();
      final scrollable = find.descendant(
        of: find.byKey(const ValueKey('library-settings-list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('업데이트 설치'),
        180,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(starts, 0);
      await tester.tap(find.text('업데이트 설치'));
      await tester.pump();
      expect(starts, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('책장 설정'), findsOneWidget);
      handoff.complete('started');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('paper-back')).hitTestable());
      await tester.pumpAndSettle();
      expect(find.byTooltip('설정 · 업데이트 가능'), findsOneWidget);
      expect(store.data.activePageId, 'p');
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  test(
    'Disabled alerts do not perform background checks or install updates',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'info') {
          return {
            'version': '1.0.0',
            'build': '2',
            'storeName': 'Google Play',
            'nativeCheck': true,
            'alerts': false,
          };
        }
        throw PlatformException(code: 'unavailable');
      });
      final management = AppManagement(channel: channel);
      addTearDown(management.dispose);
      await management.refreshOnResume();
      expect(calls, ['info']);
      await management.checkForUpdate();
      expect(management.state, StoreUpdateState.unavailable);
      expect(management.showAlert, isFalse);
      expect(calls, ['info', 'checkUpdate']);
    },
  );

  testWidgets(
    'iOS app management opens the verified store destination',
    (tester) async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'info') {
          return {
            'version': '1.0.0',
            'build': '2',
            'storeName': 'TestFlight',
            'nativeCheck': false,
            'alerts': false,
          };
        }
        if (call.method == 'openStore') return 'opened';
        throw MissingPluginException();
      });
      final management = AppManagement(channel: channel);
      final store = MemoryStore();
      final controller = LibraryController(store, store.data);
      addTearDown(management.dispose);
      addTearDown(controller.dispose);
      await management.refreshOnResume();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LibrarySettings(
              controller: controller,
              onArchive: () {},
              appManagement: management,
            ),
          ),
        ),
      );
      final scrollable = find.descendant(
        of: find.byKey(const ValueKey('library-settings-list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('업데이트 확인'),
        180,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('TestFlight에서 확인'), findsOneWidget);
      expect(find.text('새 버전 알림'), findsNothing);
      await tester.tap(find.text('업데이트 확인'));
      await tester.pumpAndSettle();
      expect(calls, ['info', 'openStore']);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );
}
