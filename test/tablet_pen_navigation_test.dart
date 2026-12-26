import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/main.dart';

import 'page_navigation_test.dart' show field, twoPages;
import 'widget_test.dart' show MemoryStore;

void main() {
  for (final size in [const Size(768, 1024), const Size(1024, 768)]) {
    testWidgets(
      'Stylus turns paper and respects editing at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = MemoryStore()..data = twoPages();
        final before = store.data.pages.map((page) => page.text).toList();
        await tester.pumpWidget(WritingHumanApp(store: store));
        await tester.pumpAndSettle();

        Future<void> swipe(double distance) async {
          final gesture = await tester.startGesture(
            tester.getCenter(field) - Offset(distance / 2, 0),
            kind: PointerDeviceKind.stylus,
          );
          for (var i = 0; i < 12; i++) {
            await gesture.moveBy(Offset(distance / 12, 0));
            await tester.pump(const Duration(milliseconds: 18));
          }
          await gesture.up();
          await tester.pumpAndSettle();
        }

        await swipe(-300);
        expect(store.data.activePageId, 'two');
        await swipe(300);
        expect(store.data.activePageId, 'one');
        await tester.tap(field);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
        await swipe(-300);
        expect(store.data.activePageId, 'one');
        expect(store.data.pages.map((page) => page.text), before);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }
}
