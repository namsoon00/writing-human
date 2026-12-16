import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_object_preview.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_checkpoint.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_home.dart';
import 'package:writing_human/cafe/cafe_atmosphere.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/data/model.dart';
import 'package:writing_human/data/sqlite_store.dart';
import 'package:writing_human/ui/cafe_screen.dart';
import 'package:writing_human/ui/cafe_scene.dart';

class FailingRoomStore extends MemoryCafeSpaceStore {
  bool reject = false;
  int saves = 0;
  @override
  Future<void> save(CafeSpace v) async {
    saves++;
    if (reject) throw StateError('injected storage failure');
    await super.save(v);
  }
}

void main() {
  test(
    'Furniture transforms carry props, approach and seat together; invalid changes keep the old room',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      expect(c.world.validateLayout(), isNull);
      expect(c.world.linkedWorld.validateLayout(), isNull);
      const cupId = 'desk.window.cup';
      const cupMove = CafePoint(.02, 0, .03);
      final previousCup = c.world.objects[cupId]!.pivot;
      final cupPose = c.space.pose(cupId);
      final group = c.world.objects['desk.window']!.pivot;
      final originalApproach = c.world.targetApproach(CafeTarget.window);
      final next = c.space.copy(
        poses: {
          'desk.window': const CafePose(x: .20, z: -.19, turn: math.pi / 36),
          cupId: cupPose.copy(
            x: cupPose.x + cupMove.x,
            z: cupPose.z + cupMove.z,
          ),
        },
      );
      expect(c.applySpace(next), isNull);
      final cup = c.world.objects[cupId]!.pivot;
      final local = previousCup + cupMove - group;
      final expected =
          group +
          CafePoint(
            local.x * math.cos(math.pi / 36) -
                local.z * math.sin(math.pi / 36) +
                .20,
            local.y,
            local.x * math.sin(math.pi / 36) +
                local.z * math.cos(math.pi / 36) +
                -.19,
          );
      expect((cup - expected).length, lessThan(1e-8));
      expect(
        c.world.targetApproach(CafeTarget.window).x,
        greaterThan(originalApproach.x),
      );
      final saved = c.space.encode();
      expect(
        c.applySpace(
          c.space.copy(
            poses: {
              ...c.space.poses,
              'desk.window.cup': const CafePose(x: 1.4),
            },
          ),
        ),
        isNotNull,
      );
      expect(c.space.encode(), saved);
      expect(
        c.applySpace(
          c.space.copy(
            poses: {...c.space.poses, 'desk.window': const CafePose(x: -1.4)},
          ),
        ),
        isNotNull,
      );
      expect(c.space.encode(), saved);
    },
  );

  test(
    'SQLite reopen restores per-account space and a failed write keeps the last good row and manuscript',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('personal-cafe-test-');
      final file = '${dir.path}/library.db';
      var db = await SqliteLibraryStore.open(file, factory: databaseFactoryFfi);
      try {
        const library = Library(
          books: [Book(id: 'b', title: 'my book')],
        );
        await db.save(library);
        final a = await db.openSpaceStore('account-a');
        final config = const CafeSpace().copy(
          atmosphere: const CafeAtmosphere(
            flow: false,
            volume: .13,
            rain: .7,
            water: .2,
            leaves: .8,
            music: 0,
          ),
          brightness: 1.15,
          home: const CafeHome(
            mood: 2,
            topic: 1,
            seat: 'windowMiddle',
            chair: 'desk.windowMiddle.chair',
            pinned: '지금의 한 문장.',
          ),
          amounts: const {'desk.window.cup': 1},
          uses: const {'plant.3.77_-3.9': true},
          finishes: const {'shared.cup': 1, 'desk.window.cup': 2},
          accents: const {'shared.chair.right.1': 2},
          states: const {'quiet.book': false, 'lamp.0.0_0.68': false},
          lights: const {'lamp.0.0_-0.83': .5},
          cupFull: false,
          bookOpen: false,
          doorOpen: false,
          selectedBookId: 'b',
          poses: const {'shared.cup': CafePose(x: .1, turn: .3)},
          frames: const {'frame.2.44_4.84': 1},
          art: const {'frame.2.44_4.84': 2},
        );
        const visit = CafeCheckpoint(
          camera: CafeCamera.meditation,
          bodyYaw: 0,
          courtyard: true,
          rest: CafeTarget.meditation,
        );
        await (a as CafeCheckpointStore).saveCheckpoint(visit);
        await a.save(config);
        expect(
          (await (await db.openSpaceStore('account-b')).load()).encode(),
          const CafeSpace().encode(),
        );
        await db.db.execute(
          "CREATE TRIGGER fail_room BEFORE INSERT ON cafe_space BEGIN SELECT RAISE(ABORT, 'injected'); END",
        );
        await expectLater(
          a.save(config.copy(brightness: .8)),
          throwsA(anything),
        );
        expect((await a.load()).encode(), config.encode());
        expect((await db.load()).encode(), library.encode());
        await db.db.execute('DROP TRIGGER fail_room');
        await db.close();
        db = await SqliteLibraryStore.open(file, factory: databaseFactoryFfi);
        expect(
          (await (await db.openSpaceStore('account-a')).load()).encode(),
          config.encode(),
        );
        final returned = await db.openSpaceStore('account-a');
        expect(
          (await (returned as CafeCheckpointStore).loadCheckpoint())?.rest,
          CafeTarget.meditation,
        );
        final other = await db.openSpaceStore('account-b');
        expect(await (other as CafeCheckpointStore).loadCheckpoint(), isNull);
        await db.db.update(
          'cafe_space',
          {'payload': 'broken'},
          where: 'scope = ?',
          whereArgs: ['account-a'],
        );
        await expectLater(
          (await db.openSpaceStore('account-a')).load(),
          throwsFormatException,
        );
        expect((await db.load()).encode(), library.encode());
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'Room decoding rejects damaged versions, nonfinite positions and invalid light ranges',
    () {
      for (final raw in ['{}', '{"version":2}', '{"version":1,"poses":[]}']) {
        expect(() => CafeSpace.decode(raw), throwsFormatException);
      }
      expect(
        () => CafeSpace.decode(const CafeSpace(brightness: 3).encode()),
        throwsFormatException,
      );
      expect(
        () => CafeSpace.decode(
          const CafeSpace(poses: {'shared': CafePose(x: 12)}).encode(),
        ),
        throwsFormatException,
      );
    },
  );

  test('Portrait previews also frame lights and objects next to walls', () {
    final world = CafeWorld(reducedDetail: true);
    const size = Size(390, 504);
    for (final (room, id) in [
      (world, 'lamp.desk.window'),
      (world, 'shared.vase'),
      (world, CafeWorld.readingChairId),
      (world.linkedWorld, 'garden.canopy.-140.-1170'),
    ]) {
      final camera = cafeObjectPreview(
        room,
        id,
        CafeCamera.entrance.position,
        size,
      );
      expect(camera, isNotNull, reason: id);
      for (final face in room.facesForObject(id)) {
        for (final point in face.points) {
          final projected = CafeRenderer.project(point, camera!, size);
          expect(projected, isNotNull, reason: id);
          expect((Offset.zero & size).contains(projected!), isTrue, reason: id);
        }
      }
    }
  });

  testWidgets(
    'The yard table stays in view while its finish changes and can be undone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 672);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = FailingRoomStore();
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            initialSeat: CafeSeat.garden,
            preparedOriginal: (
              title: '장면의 원문',
              text: '장면에는 원문 카드가 겹치지 않아요.',
              citation: '검증',
            ),
            spaceStore: store,
            onWrite: (_, _) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scene = find.byType(CafeScene);
      final c = tester.widget<CafeScene>(scene).controller;
      final write = find.byKey(const ValueKey('cafe-begin-transcription'));
      expect(tester.getRect(scene).height, 672);
      expect(tester.getTopLeft(write).dy, greaterThan(580));
      expect(find.text('장면에는 원문 카드가 겹치지 않아요.'), findsNothing);
      final edit = find.byKey(const ValueKey('room-edit'));
      final guide = find.byTooltip('공간 안내');
      expect(tester.getCenter(edit).dy, tester.getCenter(guide).dy);
      expect(tester.getCenter(edit).dx, lessThan(tester.getCenter(guide).dx));
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final standing = c.camera;
      await tester.tap(find.byKey(const ValueKey('room-find-object')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('room-object-search')),
        '필사 테이블',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-object-garden.table')));
      await tester.pumpAndSettle();

      const table = 'garden.table';
      final rendered = tester.getRect(scene);
      final dock = tester.getRect(
        find.byKey(const ValueKey('room-decoration-dock')),
      );
      expect(rendered.bottom, dock.top);
      expect(rendered.height, greaterThan(400));
      expect(tester.widget<CafeScene>(scene).previewObjectId, table);
      expect(c.camera, same(standing));
      final preview = cafeObjectPreview(
        c.world,
        table,
        standing.position,
        rendered.size,
      )!;
      final tableFaces = c.world.faces.where((f) => f.objectId == table);
      for (final point in tableFaces.expand((f) => f.points)) {
        final screen = CafeRenderer.project(point, preview, rendered.size)!;
        expect((Offset.zero & rendered.size).contains(screen), isTrue);
      }
      final finish = find.byKey(
        const ValueKey('room-option-garden.table-원목-1'),
      );
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(c.space.finish(table), 1);
      expect(store.value.finish(table), 0);
      await tester.tap(find.byKey(const ValueKey('room-undo')));
      await tester.pumpAndSettle();
      expect(c.space.finish(table), 0);
      await tester.tap(find.byKey(const ValueKey('room-inspect')));
      await tester.pumpAndSettle();
      expect(tester.widget<CafeScene>(scene).previewObjectId, isNull);
      expect(c.camera, same(standing));
      await tester.tap(find.byKey(const ValueKey('room-cancel')));
      await tester.pumpAndSettle();
      expect(tester.getRect(scene).height, 672);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Room save failure stays editable; cancel and re-entry restore last successful settings',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = FailingRoomStore();
      Widget screen(Key key) => MaterialApp(
        home: CafeScreen(
          key: key,
          books: const [],
          spaceStore: store,
          onWrite: (seat, book) async => true,
          onLeave: () {},
          onRetry: () {},
        ),
      );
      await tester.pumpWidget(screen(const ValueKey('first')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-edit')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('room-brightness')),
        const Offset(80, 0),
      );
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      final desired = c.space.brightness;
      expect(desired, greaterThan(1));
      store.reject = true;
      await tester.ensureVisible(find.byKey(const ValueKey('room-finish')));
      await tester.tap(find.byKey(const ValueKey('room-finish')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('room-error')), findsOneWidget);
      expect(store.value.brightness, 1);
      expect(c.space.brightness, desired);
      store.reject = false;
      await tester.tap(find.byKey(const ValueKey('room-finish')));
      await tester.pumpAndSettle();
      expect(store.value.brightness, desired);
      await tester.pumpWidget(screen(const ValueKey('reopened')));
      await tester.pumpAndSettle();
      final reopened = tester
          .widget<CafeScene>(find.byType(CafeScene))
          .controller;
      expect(reopened.space.brightness, desired);
      await tester.tap(find.byKey(const ValueKey('room-edit')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('room-brightness')),
        const Offset(-100, 0),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('room-cancel')));
      await tester.tap(find.byKey(const ValueKey('room-cancel')));
      await tester.pumpAndSettle();
      expect(reopened.space.brightness, desired);
      expect(store.value.brightness, desired);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Unreadable room settings cannot be overwritten with an empty room; retry loads the saved value',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = UnreadableRoomStore();
      store.value = const CafeSpace(brightness: 1.2);
      await tester.pumpWidget(
        MaterialApp(
          home: CafeScreen(
            books: const [],
            spaceStore: store,
            onWrite: (seat, book) async => true,
            onLeave: () {},
            onRetry: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('room-error')), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('room-edit')))
            .onPressed,
        isNull,
      );
      expect(store.writes, 0);
      store.unreadable = false;
      await tester.tap(find.text('다시 불러오기'));
      await tester.pumpAndSettle();
      final c = tester.widget<CafeScene>(find.byType(CafeScene)).controller;
      expect(c.space.brightness, 1.2);
      expect(store.writes, 0);
      expect(find.byKey(const ValueKey('room-error')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}

class UnreadableRoomStore extends MemoryCafeSpaceStore {
  bool unreadable = true;
  int writes = 0;
  @override
  Future<CafeSpace> load() async {
    if (unreadable) {
      throw const FormatException('injected');
    }
    return value;
  }

  @override
  Future<void> save(CafeSpace v) async {
    writes++;
    await super.save(v);
  }
}
