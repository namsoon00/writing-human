import 'dart:math' as math;
import 'dart:ui' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_frame_budget.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';

void main() {
  test('Sustained work reduces scenery and steady frames restore detail', () {
    final budget = CafeFrameBudget();
    budget.sample(.35);
    expect(budget.economy, isFalse);
    final uneven = CafeFrameBudget();
    for (var i = 0; i < 17; i++) {
      uneven.sample(.033);
    }
    expect(uneven.economy, isTrue);

    for (var i = 0; i < 9; i++) {
      budget.sample(.12);
    }
    expect(budget.economy, isTrue);
    for (var i = 0; i < 200; i++) {
      budget.sample(.026);
    }
    expect(budget.economy, isTrue);
    for (var i = 0; i < 140; i++) {
      budget.sample(.026);
    }
    expect(budget.economy, isFalse);
  });

  test('A turn out of view skips the linked room and its animated water', () {
    final world = CafeWorld();
    const size = Size(390, 844);
    CafeRenderer frame(double yaw) => CafeRenderer(
      world: world,
      camera: CafeCamera(position: const CafePoint(-1, 1.62, 0), yaw: yaw),
    );
    final kitchen = frame(math.pi / 2);
    final window = frame(-math.pi / 2);
    final geometry = CafeGpuGeometry(kitchen);
    final mask = geometry.visibleRooms(kitchen, size);
    expect(mask, 1);
    expect(
      geometry.moving(kitchen, visibleRooms: mask).every((b) => b.room == 0),
      isTrue,
    );
    expect(geometry.visibleRooms(window, size), 3);
    expect(geometry.moving(window).any((b) => b.room == 1), isTrue);
    final crossing = CafeRenderer(
      world: world,
      camera: const CafeCamera(
        position: CafePoint(-4.6, 1.62, 0),
        yaw: math.pi / 2,
      ),
    );
    expect(geometry.visibleRooms(crossing, size), 3);
  });

  test('Veranda lighting is shared by both room batches by day and night', () {
    final cafe = CafeWorld();
    List<double> light(CafeWorld world, int hour) {
      final renderer = CafeRenderer(
        world: world,
        camera: CafeCamera.entrance,
        localTime: DateTime(2026, 12, 9, hour),
      );
      final geometry = CafeGpuGeometry(renderer);
      final rooms = geometry.rooms(renderer);
      expect(rooms.first['veranda'], rooms.last['veranda']);
      expect(rooms.first['verandaBay'], [
        world.verandaOrigin.x,
        world.verandaOrigin.z,
        world.verandaOutward.x,
        world.verandaOutward.z,
      ]);
      final crossed = CafeRenderer(
        world: world.linkedWorld,
        camera: world.linkedCamera(renderer.camera),
        localTime: renderer.localTime,
      );
      expect(
        geometry.rooms(crossed).first['verandaBay'],
        rooms.first['verandaBay'],
      );
      return rooms.first['veranda']! as List<double>;
    }

    final day = light(cafe, 12), night = light(cafe, 22);
    expect(light(cafe.linkedWorld, 12), day);
    expect(light(cafe.linkedWorld, 22), night);
    expect(night[0], lessThan(day[0]));
    expect(night[0] - night[2], greaterThan(day[0] - day[2]));
  });

  test('Yard grass is grouped by position apart from structural geometry', () {
    final room = CafeWorld(courtyard: true);
    final batches = CafeGpuGeometry(
      CafeRenderer(world: room, camera: CafeCamera.courtyardEntrance),
    ).staticBatches();
    final grass = batches.where((b) => b.key.contains(':grass:'));
    expect(grass.length, greaterThan(4));
    for (final chunk in grass) {
      expect(chunk.detailBounds[3], lessThan(4));
      expect(chunk.detailRange, greaterThan(0));
    }
    expect(batches.where((b) => b.detailRange == 0), isNotEmpty);
  });

  test('Orbit reuses stationary avatar buffers but walking updates them', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    CafeRenderer painter() => CafeRenderer(
      world: c.world,
      camera: c.viewCamera,
      avatar: c.avatar.faces,
    );
    final first = painter(), g = CafeGpuGeometry(first);
    List<CafeGpuBatch> body(CafeRenderer p) =>
        g.moving(p).where((b) => b.key.endsWith(':avatar')).toList();
    final before = body(first), avatar = c.avatar;
    c.look(.2, .08);
    expect(c.avatar, same(avatar));
    final after = body(painter());
    expect(after.length, before.length);
    for (var i = 0; i < before.length; i++) {
      expect(after[i].data, same(before[i].data));
    }
    c.advanceCamera(
      CafeCamera(position: c.camera.position + const CafePoint(.1, 0, 0)),
      dt: .1,
      walking: true,
    );
    expect(body(painter()).first.data, isNot(same(before.first.data)));
  });
  test('Courtyard buffers follow the water clock, independently of gaze', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    CafeRenderer painter(double time) =>
        CafeRenderer(world: c.world, camera: c.viewCamera, time: time);
    final geometry = CafeGpuGeometry(painter(0));
    CafeGpuBatch water(double time) => geometry
        .moving(painter(time))
        .firstWhere((batch) => batch.key.endsWith(':ambient'));
    final original = water(0).data;
    c.look(.25, -.07);
    expect(water(0).data, same(original));
    expect(water(.2).data, isNot(same(original)));
  });

  test('Walking reuses decorative meshes between their updates', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    CafeRenderer frame(
      double time, {
      bool movingView = true,
      bool reducedDetail = false,
    }) => CafeRenderer(
      world: c.world,
      camera: c.viewCamera,
      avatar: c.avatar.faces,
      time: time,
      movingView: movingView,
      reducedDetail: reducedDetail,
    );
    final geometry = CafeGpuGeometry(frame(0));
    List<CafeGpuBatch> decoration(CafeRenderer p) => geometry
        .moving(p)
        .where((b) => b.key.endsWith(':effects') || b.key.endsWith(':ambient'))
        .toList();
    final before = decoration(frame(.01));
    expect(before, isNotEmpty);
    c.updateCamera(c.camera.moved(.03, 0), face: false);
    final during = decoration(frame(.04));
    expect(during.length, before.length);
    for (var i = 0; i < before.length; i++) {
      expect(during[i].data, same(before[i].data));
    }
    final next = decoration(frame(.11));
    expect(next.first.data, isNot(same(before.first.data)));
    expect(
      decoration(frame(.12, movingView: false)).first.data,
      isNot(same(next.first.data)),
    );
    final mobile = decoration(frame(.01, reducedDetail: true)).first.data;
    expect(
      decoration(frame(.11, reducedDetail: true)).first.data,
      same(mobile),
    );
    expect(
      decoration(frame(.13, reducedDetail: true)).first.data,
      isNot(same(mobile)),
    );
  });

  test('Lamp halos reuse buffers while moving in the same direction', () {
    final world = CafeWorld();
    CafeRenderer frame(double x, double yaw, double time) => CafeRenderer(
      world: world,
      camera: CafeCamera(position: CafePoint(x, 1.62, 0), yaw: yaw),
      time: time,
      movingView: true,
    );
    final g = CafeGpuGeometry(frame(-1, 0, 0));
    CafeGpuBatch halos(CafeRenderer p) => g
        .moving(p, visibleRooms: 1)
        .firstWhere((b) => b.key.endsWith(':halos'));
    final start = halos(frame(-1, 0, 0)).data;
    expect(halos(frame(-.3, .02, 1)).data, same(start));
    expect(halos(frame(-.3, .4, 1)).data, isNot(same(start)));
  });

  test('Face pigments keep their color and receive scene lighting', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final g = CafeGpuGeometry(
      CafeRenderer(world: c.world, camera: c.viewCamera),
    );
    final face = c.avatar.faces.firstWhere(
      (f) => f.part == 'face' && f.vertexColors!.toSet().length > 1,
    );
    final pigment = face.vertexColors!.first;
    final values = g.batches([face], 0).single.values;
    expect(values[8], closeTo(pigment.r, 1e-6));
    expect(values[9], closeTo(pigment.g, 1e-6));
    expect(values[10], closeTo(pigment.b, 1e-6));
    expect(values[12], 0);
    final prelit = CafeFace(
      face.points,
      face.color,
      vertexColors: face.vertexColors,
    );
    expect(g.batches([prelit], 0).single.values[12], 1);
    const corners = [
      CafePoint(-.3, 0, -.5),
      CafePoint(.3, 0, -.5),
      CafePoint(.3, 0, .5),
      CafePoint(-.3, 0, .5),
    ];
    final quad = CafeFace(corners, face.color);
    final packed = g.batches([quad], 0).single.data;
    expect(packed.length, 6 * 16);
    for (final (index, corner) in [0, 1, 2, 0, 2, 3].indexed) {
      final offset = index * 16;
      expect(packed[offset], closeTo(corners[corner].x, 1e-6));
      expect(packed[offset + 1], closeTo(corners[corner].y, 1e-6));
      expect(packed[offset + 2], closeTo(corners[corner].z, 1e-6));
    }
  });
  test('GPU batches retain shared world coordinates, IDs and saved values', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final saved = c.space.encode();
    final g = CafeGpuGeometry(
      CafeRenderer(
        world: c.world,
        camera: c.viewCamera,
        avatar: c.avatar.faces,
      ),
    );
    final batches = g.staticBatches();
    expect(batches, isNotEmpty);
    for (final b in batches) {
      expect(b.values.length % 48, 0);
      expect(b.values.every((v) => v.isFinite), isTrue);
    }
    expect(g.id('shared.cup'), greaterThan(0));
    final dynamic = g.moving(
      CafeRenderer(
        world: c.world,
        camera: c.viewCamera,
        avatar: c.avatar.faces,
      ),
    );
    for (final b in dynamic) {
      for (var i = 13; i < b.values.length; i += 16) {
        expect(
          b.values[i],
          0,
          reason: 'Held geometry is not hidden with its static original',
        );
      }
    }
    final p = const CafePoint(1, 2, 3);
    final linked = c.world.linkedCamera(
      const CafeCamera(position: CafePoint(1, 2, 3)),
    );
    final back = g.transform(linked.position, 1);
    expect((back - p).length, lessThan(1e-9));
    expect(c.space.encode(), saved);
  });
  test(
    'A held cup eases the observer beside the shoulder without turning the person',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      final before = c.viewCamera, body = c.bodyYaw;
      c.performUse('shared.cup', CafeUseKind.pickUp);
      c.advanceUse(.5);
      final halfway = c.viewCamera;
      c.advanceUse(1);
      c.finishUse();
      final held = c.viewCamera;
      expect((halfway.position - before.position).length, greaterThan(.05));
      expect((held.position - before.position).length, greaterThan(.10));
      expect(c.bodyYaw, body);
      expect(held.isFinite, isTrue);
    },
  );
  test('At a desk, holding the cup keeps the camera at seated eye level', () {
    final c = CafeViewController(seat: CafeSeat.shared);
    addTearDown(c.dispose);
    final eye = c.viewCamera;
    expect(eye, same(c.camera));
    c.performUse('shared.cup', CafeUseKind.pickUp);
    c.advanceUse(.5);
    expect(c.viewCamera, same(eye));
    c.finishUse();
    expect(c.viewCamera, same(eye));
    final held = cafeHeldPoint(eye, CafeItemType.cup, c.useFrame!);
    expect(eye.toView(held).z, greaterThan(0));
  });
  test(
    'Low shoe benches do not collapse the orbit into a distorted close-up',
    () {
      final c = CafeViewController()..inCourtyard = true;
      addTearDown(c.dispose);
      c.updateCamera(
        const CafeCamera(position: CafePoint(-3, 1.62, -12.6), yaw: math.pi),
      );
      final eye = c.viewCamera;
      expect((eye.position - c.camera.position).length, greaterThan(1.8));
      expect(eye.lens, greaterThan(.65));
    },
  );
  test(
    'Neutral legs are almost straight and fingers hang along relaxed forearms',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      final body = c.avatar;
      final knee = body.faces
          .where((f) => f.part == 'trousers')
          .expand((f) => f.points)
          .where((p) => p.y > .25 && p.y < .35)
          .toList();
      final origin = c.camera.position;
      final forward = CafePoint(math.sin(c.bodyYaw), 0, -math.cos(c.bodyYaw));
      expect(
        knee.map((p) => (p - origin).dot(forward)).reduce(math.max),
        lessThan(.13),
      );
      final fingers = body.faces
          .where((f) => f.part == 'finger')
          .expand((f) => f.points);
      expect(fingers.map((p) => p.y).reduce(math.max), lessThan(.87));
      expect(body.faces.any((f) => f.part == 'knit.shoulder'), isTrue);
      c.sit(CafeSeat.shared);
      c.updateCamera(c.destination!);
      c.finishTravel();
      expect(
        c.avatar.faces.every((f) => f.points.every((p) => p.isFinite)),
        isTrue,
      );
    },
  );
}
