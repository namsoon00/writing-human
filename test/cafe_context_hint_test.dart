import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/ui/cafe_guide.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

void main() {
  testWidgets(
    'A single nearby label follows the gaze and every destination remains in the guide',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            onWrite: (seat, book) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      final labels = find.byWidgetPredicate(
        (w) =>
            w is TextButton &&
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('cafe-object-'),
      );
      expect(labels.evaluate().length, lessThanOrEqualTo(1));
      c.updateCamera(
        const CafeCamera(
          position: CafePoint(3.0, 1.62, -2.25),
          yaw: math.pi / 2,
          pitch: -.08,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('cafe-object-recommendations')),
        findsOneWidget,
      );
      expect(labels, findsOneWidget);
      // Gaze dragging gives the scene priority; release restores the label.
      final gesture = await tester.startGesture(
        tester.getTopLeft(
              find.byKey(const ValueKey('cafe-third-person-view')),
            ) +
            const Offset(50, 300),
      );
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      expect(labels, findsNothing);
      await gesture.up();
      await tester.pump();
      expect(labels, findsOneWidget);
      c.updateCamera(
        const CafeCamera(
          position: CafePoint(.7, 1.62, 3.6),
          yaw: math.pi,
          pitch: .4,
        ),
      );
      await tester.pump();
      // The former street doorway is now an ordinary wall.
      expect(
        find.byKey(const ValueKey('cafe-object-recommendations')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('cafe-object-exit')), findsNothing);
      expect(labels.evaluate().length, lessThanOrEqualTo(1));
      final savedCamera = c.viewCamera;
      await tester.tap(find.byTooltip('공간 안내'));
      await tester.pumpAndSettle();
      for (final target in c.world.targets) {
        expect(
          find.byKey(
            target.seat == null
                ? ValueKey('cafe-guide-${target.name}')
                : ValueKey('cafe-seat-${target.seat!.name}'),
          ),
          findsOneWidget,
        );
      }
      final yardTab = find.byKey(const ValueKey('cafe-guide-yard-tab'));
      await tester.tap(yardTab);
      await tester.pumpAndSettle();
      expect(find.text('황토길 산책'), findsOneWidget);
      expect(find.text('손이 닿는 곳'), findsNothing);
      expect(c.inCourtyard, isFalse);
      await tester.tap(find.byTooltip('공간 설정'));
      await tester.pumpAndSettle();
      expect(find.text('빛과 날씨'), findsOneWidget);
      expect(find.text('황토길 산책'), findsNothing);
      await tester.tap(find.byTooltip('공간 둘러보기'));
      await tester.pumpAndSettle();
      expect(find.text('황토길 산책'), findsOneWidget);
      await tester.tap(find.byTooltip('카페로 돌아가기'));
      await tester.pumpAndSettle();
      expect(c.viewCamera, same(savedCamera));
      c.sit(CafeSeat.window);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cafe-start-writing')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('공간 안내'));
      await tester.pumpAndSettle();
      final more = find.byKey(const ValueKey('cafe-guide-more-nearby'));
      final lamp = find.byKey(const ValueKey('cafe-guide-lamp.desk.window'));
      if (lamp.evaluate().isEmpty) {
        await tester.ensureVisible(more);
        await tester.tap(more);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(lamp);
      final lampBounds = tester.getRect(lamp);
      final lampWasOn = c.space.state('lamp.desk.window');
      expect(lampBounds.height, greaterThanOrEqualTo(48));
      await tester.tap(lamp);
      await tester.pumpAndSettle();
      expect(find.text('공간 둘러보기'), findsNothing);
      expect(c.space.state('lamp.desk.window'), isNot(lampWasOn));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Explore cards stay usable at 320 pixels and 160% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const Scaffold(
          body: CafeGuide(
            inCourtyard: false,
            barefoot: false,
            nearby: [
              CafeGuideAction(
                'lamp.desk.window',
                '스탠드 끄기',
                icon: Icons.lightbulb_outline,
              ),
            ],
            deskActions: [],
            settings: [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final writing = find.byKey(const ValueKey('cafe-seat-window'));
    final tea = find.byKey(const ValueKey('cafe-guide-window-tea'));
    expect(
      tester.getTopLeft(tea).dy,
      greaterThan(tester.getBottomLeft(writing).dy),
    );
    await tester.ensureVisible(find.text('손이 닿는 곳'));
    await tester.pumpAndSettle();
    expect(find.text('스탠드 끄기'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cafe-guide-yard-tab')));
    await tester.pumpAndSettle();
    expect(find.text('황토길 산책'), findsOneWidget);
    expect(find.text('스탠드 끄기'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
