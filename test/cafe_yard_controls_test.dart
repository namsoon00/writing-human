import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

void main() {
  testWidgets(
    'Yard guide supports barefoot rest and return without creating writing',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = MemoryCafeSpaceStore()
        ..value = const CafeSpace(doorOpen: false);
      var writes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            spaceStore: store,
            onWrite: (_, _) async {
              writes++;
              return true;
            },
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      final saved = store.value.encode();
      Future<void> guide(String name, {bool finish = true}) async {
        await tester.tap(find.byTooltip('공간 안내'));
        await tester.pumpAndSettle();
        final choice = find.byKey(ValueKey('cafe-guide-$name'));
        await tester.ensureVisible(choice);
        await tester.pumpAndSettle();
        await tester.tap(choice);
        if (finish) {
          await tester.pumpAndSettle();
        } else {
          for (var i = 0; i < 12 && !c.travelling; i++) {
            await tester.pump(const Duration(milliseconds: 45));
          }
        }
      }

      await tester.tap(find.byTooltip('공간 안내'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cafe-guide-yard-tab')));
      await tester.pumpAndSettle();
      expect(c.inCourtyard, isFalse);
      final meditation = find.byKey(const ValueKey('cafe-guide-meditation'));
      await tester.ensureVisible(meditation);
      await tester.tap(meditation);
      await tester.pumpAndSettle();
      expect(c.inCourtyard, isTrue);
      expect(c.meditating, isTrue);
      await guide('barefoot');
      expect(c.barefoot, isTrue, reason: 'The guide changes shoes on arrival');
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      await guide('bell', finish: false);
      expect(c.travelling, isTrue);
      expect(c.bellAt, isNull);
      c.look(0, 0);
      await tester.pumpAndSettle();
      expect(c.bellAt, isNull, reason: 'Stopping the walk cancels its action');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      await guide('bell');
      expect(c.bellAt, isNotNull, reason: 'The guide rings on arrival');
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      expect(c.startStroll(), isTrue);
      await tester.pump();
      final stop = find.byKey(const ValueKey('cafe-stroll-stop'));
      expect(stop, findsOneWidget);
      await tester.tap(stop);
      await tester.pump();
      expect(c.strolling, isFalse);
      expect(c.travelling, isFalse);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      await guide('meditation');
      expect(c.meditating, isTrue);
      expect(c.avatar.meditation, 1);
      expect(find.text('명상 자리 · 편하게 숨을 쉬어요.'), findsOneWidget);
      await guide('trailRest');
      expect(c.resting, isTrue);
      expect(c.meditating, isFalse);
      await guide('cafeReturn');
      expect(c.inCourtyard, isFalse);
      expect(c.barefoot, isFalse);
      expect(writes, 0);
      expect(store.value.encode(), saved);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
