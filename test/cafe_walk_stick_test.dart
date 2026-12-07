import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/ui/cafe_scene.dart';

void main() {
  final ring = find.byKey(const ValueKey('cafe-walk-stick'));
  test('Diagonal walking keeps its clear component along furniture', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.obstacles
      ..clear()
      ..add(const Rect.fromLTWH(0, -2, 1, 4));
    c.updateCamera(const CafeCamera(position: CafePoint(-.23, 1.62, 0)));
    for (var i = 0; i < 10; i++) {
      expect(c.freeStep(.035, .04, .1), isTrue);
      expect(c.world.canStand(c.camera.position), isTrue);
    }
    expect(c.camera.position.x, closeTo(-.23, 1e-8));
    expect(c.camera.position.z, closeTo(-.4, 1e-8));
    expect(c.freeStep(.04, 0, .1), isFalse);
    var repaints = 0;
    c.addListener(() => repaints++);
    expect(c.freeStep(.04, 0, .1), isFalse);
    expect(repaints, 0);
  });

  testWidgets(
    'A held thumb travels the same distance across uneven frame intervals',
    (tester) async {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.world.faces.clear();
      c.world.plants.clear();
      const start = CafeCamera(position: CafePoint(2.8, 1.62, 2.8));
      c.updateCamera(start);
      await tester.pumpWidget(
        MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
      );
      Future<double> walk(List<int> intervals) async {
        final left = await tester.startGesture(const Offset(100, 480));
        await left.moveBy(const Offset(0, -40));
        await tester.pump();
        for (final ms in intervals) {
          await tester.pump(Duration(milliseconds: ms));
        }
        final distance = (start.position - c.camera.position).length;
        await left.up();
        await tester.pump();
        c.updateCamera(start);
        await tester.pump();
        return distance;
      }

      final regular = await walk(List.filled(25, 40));
      final uneven = await walk([
        for (var i = 0; i < 5; i++) ...[120, 80],
      ]);
      expect(regular, greaterThan(.4));
      expect(uneven, closeTo(regular, .003));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Left thumb walks while the right thumb looks; release stops', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.updateCamera(const CafeCamera(position: CafePoint(2.8, 1.62, 2.8)));
    c.world.faces.clear();
    c.world.plants.clear();
    await tester.pumpWidget(
      MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
    );
    final start = c.camera.position;
    final left = await tester.startGesture(const Offset(100, 480));
    await tester.pump();
    expect(ring, findsNothing);
    await left.moveBy(const Offset(0, -35));
    await tester.pump();
    expect(tester.getCenter(ring), const Offset(100, 480));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 32));
    }
    expect((c.camera.position - start).length, greaterThan(.015));
    final yaw = c.camera.yaw, position = c.camera.position;
    final right = await tester.startGesture(const Offset(600, 420));
    await right.moveBy(const Offset(25, 0));
    await right.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 32));
    expect(c.camera.yaw, isNot(closeTo(yaw, .01)));
    await right.up();
    await tester.pump(const Duration(milliseconds: 32));
    expect(ring, findsOneWidget);
    expect((c.camera.position - position).length, greaterThan(.001));
    // A second fingertip can briefly land and lift between look gestures.
    await tester.tapAt(const Offset(590, 385));
    await tester.pump(const Duration(milliseconds: 32));
    expect(ring, findsOneWidget);
    expect(c.travelling, isFalse);
    await left.up();
    await tester.pump();
    final end = c.camera.position;
    expect(ring, findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.camera.position, end);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Returning to the center stops; cancel and covering the scene discard the thumb',
    (tester) async {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.updateCamera(const CafeCamera(position: CafePoint(2.8, 1.62, 2.8)));
      c.world.faces.clear();
      c.world.plants.clear();
      Widget scene(bool active) => MaterialApp(
        home: TickerMode(
          enabled: active,
          child: CafeScene(controller: c, hardwareRendering: false),
        ),
      );
      await tester.pumpWidget(scene(true));
      const center = Offset(100, 480);
      final left = await tester.startGesture(center);
      await left.moveBy(const Offset(25, -30));
      await tester.pump(const Duration(milliseconds: 32));
      await left.moveTo(center);
      await tester.pump(const Duration(milliseconds: 32));
      final pos = c.camera.position;
      await tester.pump(const Duration(milliseconds: 32));
      expect(c.camera.position, pos);
      await left.cancel();
      await tester.pump();
      expect(ring, findsNothing);
      final again = await tester.startGesture(center);
      await again.moveBy(const Offset(0, -32));
      await tester.pump();
      expect(ring, findsOneWidget);
      await tester.pumpWidget(scene(false));
      await tester.pump();
      expect(ring, findsNothing);
      final interrupted = c.camera.position;
      await tester.pumpWidget(scene(true));
      await again.up();
      await tester.pump();
      expect(c.camera.position, interrupted);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Mouse drags and seated touch drags only look around', (
    tester,
  ) async {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.world.faces.clear();
    c.world.plants.clear();
    await tester.pumpWidget(
      MaterialApp(home: CafeScene(controller: c, hardwareRendering: false)),
    );
    Future<void> look(PointerDeviceKind kind) async {
      final position = c.camera.position, yaw = c.camera.yaw;
      final pointer = await tester.startGesture(
        const Offset(110, 460),
        kind: kind,
      );
      await pointer.moveBy(const Offset(26, 0));
      await pointer.moveBy(const Offset(21, 0));
      await tester.pump();
      expect(ring, findsNothing);
      expect(c.camera.yaw, isNot(closeTo(yaw, .01)));
      expect(c.camera.position, position);
      await pointer.up();
    }

    await look(PointerDeviceKind.mouse);
    c.sit(CafeSeat.window);
    c.updateCamera(c.destination!);
    c.finishTravel();
    await tester.pump();
    await look(PointerDeviceKind.touch);
    await tester.pumpWidget(const SizedBox());
  });
}
