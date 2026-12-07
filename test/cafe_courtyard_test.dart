import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/audio/cafe_ambience.dart';
import 'package:writing_human/audio/cafe_yard_voice.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_yard.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/ui/cafe_scene.dart';
import 'package:writing_human/ui/cafe_screen.dart';

void arrive(CafeViewController c) {
  c.updateCamera(c.destination!);
  c.finishTravel();
}

class _YardVoice implements CafeYardVoice {
  final played = <String>[];
  final faded = <double>[];
  void Function()? finish;
  int stops = 0, overlapping = 0, stale = 0;

  @override
  void prepare(String asset) {}

  @override
  Future<bool> play(
    String asset,
    double volume, {
    required bool Function() isCurrent,
    required void Function() onComplete,
  }) async {
    if (finish != null) overlapping++;
    if (!isCurrent()) stale++;
    played.add(asset);
    finish = onComplete;
    return true;
  }

  @override
  Future<void> setVolume(double volume) async => faded.add(volume);

  @override
  Future<void> stop() async {
    finish = null;
    stops++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('clay contacts follow walking phase on the selected trail only', () {
    final c = CafeViewController(seat: CafeSeat.garden);
    addTearDown(c.dispose);
    c.stand();
    arrive(c);
    final path = CafeYard.trail;
    final start = path[20], end = path[21];
    CafeCamera at(CafePoint point) =>
        CafeCamera(position: CafePoint(point.x, 1.62, point.z));
    c.updateCamera(at(start));
    c.advanceCamera(at(start + (end - start) * .7), dt: .5, walking: true);
    expect(c.yardFootfall, 0, reason: 'Walking to a place stays quiet');

    c.updateCamera(at(start));
    expect(c.startStroll(fromWaypoint: 20), isTrue);
    c.walkPhase = 0;
    c.advanceCamera(at(start + (end - start) * .1), dt: .2, walking: true);
    expect(c.yardFootfall, 0);
    c.advanceCamera(at(start + (end - start) * .7), dt: .7, walking: true);
    expect(c.yardFootfall, 1);
    final stone = CafeYard.stone[20];
    c.updateCamera(at(stone));
    c.advanceCamera(
      at(stone + const CafePoint(.3, 0, 0)),
      dt: .5,
      walking: true,
    );
    expect(c.yardFootfall, 1);
  });

  testWidgets('yard cues follow explicit actions and stop on departure', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final voice = _YardVoice();
    final audio = CafeCalmAudio(createVoice: () => voice);
    await tester.pumpWidget(
      MaterialApp(
        home: CafeScreen(
          books: const [],
          onWrite: (_, _) async => true,
          onLeave: () {},
          onRetry: () {},
          createYardAudio: () => audio,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scene = tester.widget<CafeScene>(find.byType(CafeScene));
    final c = scene.controller;
    final pond = find.byKey(const ValueKey('cafe-pond-audio'));

    scene.onTargetSelected!(CafeTarget.courtyard);
    await tester.pumpAndSettle();
    expect(c.inCourtyard, isTrue);
    expect(voice.played, isEmpty);
    expect(pond, findsNothing);

    scene.onTargetSelected!(CafeTarget.pond);
    await tester.pumpAndSettle();
    expect(voice.played, isEmpty);
    await tester.tap(pond);
    await tester.pumpAndSettle();
    expect(find.text('물소리 끄기'), findsOneWidget);
    expect(voice.played, [CafeYardCue.pond.asset]);

    scene.onTargetSelected!(CafeTarget.bell);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 240));
    await tester.pumpAndSettle();
    expect(pond, findsNothing);
    expect(voice.faded, hasLength(4));
    expect(voice.stops, 1);

    c.updateCamera(
      CafeCamera(position: c.world.targetApproach(CafeTarget.bell)),
    );
    scene.onTargetSelected!(CafeTarget.bell);
    await tester.pumpAndSettle();
    expect(c.bellAt, isNotNull);
    scene.onTargetSelected!(CafeTarget.bell);
    audio.play(CafeYardCue.step);
    await tester.pumpAndSettle();
    expect(voice.played, [CafeYardCue.pond.asset, CafeYardCue.bell.asset]);

    await c.performUse('garden.cup', CafeUseKind.pickUp);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cafe-use-put-down')));
    await tester.pumpAndSettle();
    expect(c.heldId, isNull);
    expect(voice.played.last, CafeYardCue.cup.asset);
    expect(voice.stops, 2);

    await tester.tap(find.byTooltip('공간 안내'));
    await tester.pumpAndSettle();
    expect(voice.stops, 3);
    expect(voice.overlapping, 0);
    expect(voice.stale, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Fish motion is visible from the window and pauses with reduced motion',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            initialSeat: CafeSeat.window,
            onWrite: (s, b) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      expect(c.inCourtyard, isFalse);
      expect(c.effectTime, greaterThan(0));
      final painted = c.effectTime;
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        c.effectTime,
        painted,
        reason: 'Decorative paints leave an input interval',
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(c.effectTime, greaterThan(painted));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      final paused = c.effectTime;
      await tester.pump(const Duration(seconds: 1));
      expect(c.effectTime, paused);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  test(
    'Courtyard travel, resting and return never cross the pond or retain a pending portal',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      expect(c.visit(CafeTarget.courtyard), isTrue);
      c.look(.1, 0);
      expect(c.inCourtyard, isFalse);
      expect(c.arrival, isNull);
      expect(c.visit(CafeTarget.courtyard), isTrue);
      arrive(c);
      expect(c.inCourtyard, isTrue);
      expect(c.world.canStand(const CafePoint(-1.2, 1.62, 1.0)), isFalse);
      expect(c.walkTo(const CafePoint(-1.2, 0, 1.0)), isFalse);
      expect(c.visit(CafeTarget.bench), isTrue);
      arrive(c);
      expect(c.resting, isTrue);
      expect(c.seat, isNull);
      expect(c.visit(CafeTarget.cafeReturn), isTrue);
      arrive(c);
      expect(c.inCourtyard, isFalse);
      expect(c.resting, isFalse);
      final again = CafeViewController(seat: CafeSeat.garden);
      addTearDown(again.dispose);
      expect(again.inCourtyard, isTrue);
      again.stand();
      arrive(again);
      expect(again.world.canStand(again.camera.position), isTrue);
    },
  );

  test('Both benches keep the avatar and observer in front of the seat', () {
    final c = CafeViewController(seat: CafeSeat.garden);
    addTearDown(c.dispose);
    for (final (target, bench, previous) in [
      (
        CafeTarget.bench,
        CafeCamera.gardenRest,
        const CafePoint(3.88, 1.18, -.7),
      ),
      (
        CafeTarget.trailRest,
        CafeCamera.trailRest,
        const CafePoint(-11.5, 1.18, -8.55),
      ),
    ]) {
      expect(c.visit(target), isTrue, reason: target.name);
      expect(c.journey.last.chairTransfer, isTrue);
      expect(
        c.world.canStand(c.journey[c.journey.length - 2].position),
        isTrue,
      );
      arrive(c);
      expect(c.restingTarget, target);

      // An old visit can point through the backrest when reopened.
      expect(
        c.restoreCheckpoint(
          CafeCheckpoint(
            camera: CafeCamera(position: previous, yaw: .75, pitch: -.30),
            bodyYaw: .75,
            courtyard: true,
            rest: target,
          ),
        ),
        isTrue,
      );
      expect(c.camera.position, same(bench.position));
      expect(c.bodyYaw, bench.yaw);
      for (final dx in [0.0, .6, .6, -.6, -.6, -.6]) {
        c.lookAround(dx, 0);
        final view = c.viewCamera;
        expect(
          (view.position - bench.position).dot(bench.forward),
          greaterThan(.4),
        );
        for (final leg in c.avatar.skeleton.legs) {
          final ankle = leg.ankle;
          expect(ankle.z, lessThan(-.17));
          expect(
            ankle.y,
            closeTo(c.avatar.skeleton.footSupport(false, 0, 0), .015),
          );
        }
      }
      c.stand();
      expect(c.journey.first.chairTransfer, isTrue);
      arrive(c);
      expect(c.resting, isFalse);
      expect(c.world.canStand(c.camera.position), isTrue);
    }
  });

  testWidgets(
    'Rest, tea and bell are explicit actions and only the notebook requests writing',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      var writes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            onWrite: (s, b) async {
              writes++;
              expect(s, CafeSeat.garden);
              return true;
            },
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      Future<void> guide(String key) async {
        await tester.tap(find.byTooltip('공간 안내'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }

      await guide('cafe-guide-courtyard');
      expect(c.inCourtyard, isTrue);
      await guide('cafe-guide-bench');
      expect(c.resting, isTrue);
      expect(writes, 0);
      await guide('cafe-guide-tea');
      expect(c.teaFilled, isTrue);
      expect(c.teaAt, isNotNull);
      expect(writes, 0);
      await guide('cafe-guide-bell');
      await guide('cafe-guide-bell');
      expect(c.bellAt, isNotNull);
      await guide('cafe-seat-garden');
      expect(writes, 0);
      await guide('cafe-seat-garden');
      expect(writes, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Courtyard motion stops for reduced motion and app backgrounding',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            initialSeat: CafeSeat.garden,
            onWrite: (s, b) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      double time() =>
          (tester
                      .widgetList<CustomPaint>(find.byType(CustomPaint))
                      .firstWhere((w) => w.painter is CafeRenderer)
                      .painter
                  as CafeRenderer)
              .time;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(time(), greaterThan(0));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final paused = time();
      await tester.pump(const Duration(seconds: 2));
      expect(time(), paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      final still = time();
      await tester.pump(const Duration(seconds: 2));
      expect(time(), still);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
