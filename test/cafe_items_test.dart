import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_renderer.dart';
import 'package:writing_human/cafe/cafe_sign_atlas.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_visit.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/source/cafe_recommended_books.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Each recommended shelf volume links to a complete bundled edition',
    () async {
      final world = CafeWorld();
      final volumes = world.objects.keys.where(
        (id) => cafeRecommendedBookForObject(id) != null,
      );
      expect(volumes, hasLength(17));
      final keys = <String>{};
      for (final id in volumes) {
        final book = cafeRecommendedBookForObject(id)!;
        expect(keys.add(book.key), isTrue);
        final coverTitle = world
            .facesForObject(id)
            .where((face) => face.part == 'recommended-book-title');
        expect(coverTitle, isNotEmpty);
        expect(
          coverTitle
              .expand((face) => face.textureCoordinates!)
              .every(
                (point) =>
                    point.dy >= (CafeSignAtlas.rows - 1) / CafeSignAtlas.rows,
              ),
          isTrue,
        );
        final chapters = await book.edition.load();
        expect(chapters, isNotEmpty, reason: book.title);
        expect(
          chapters.every((chapter) => chapter.paragraphs.isNotEmpty),
          isTrue,
          reason: book.title,
        );
        expect(book.editionLabel, matches(r'^(한국어|영어|독일어) (원문|번역)$'));
      }
      final novel = cafeRecommendedBookForObject('shelf.recommendations.1.0')!;
      expect(await novel.edition.load(), hasLength(greaterThan(1)));
    },
  );

  test('Quiet room props and garden lanterns have independent states', () {
    const pond = 'lamp.yard.pond';
    const meditation = 'lamp.yard.meditation';
    const vase = 'counter.branch.vase';
    final world = CafeWorld();
    expect(world.validateLayout(), isNull);
    expect(world.objects[vase]!.type, CafeItemType.vase);
    expect(world.objects[vase]!.defaultFinish, 1);
    expect(
      world.facesForObject(vase).any((f) => f.part == 'vase.leaf'),
      isTrue,
    );
    expect(world.objects['frame.entry.botanical']!.type, CafeItemType.frame);
    expect(
      world
          .facesForObject('frame.entry.botanical')
          .any((f) => f.surface == CafeSurface.artwork),
      isTrue,
    );

    final space = const CafeSpace().withState(pond, false);
    final garden = CafeWorld(courtyard: true, space: space);
    expect(garden.validateLayout(), isNull);
    double gain(String id) {
      final pivot = garden.objects[id]!.pivot;
      final at = garden.wallLights.indexWhere(
        (p) => p.x == pivot.x && p.z == pivot.z,
      );
      return garden.wallGains[at];
    }

    expect(gain(pond), 0);
    expect(gain(meditation), greaterThan(0));
    expect(
      garden.facesForObject(pond).any((f) => f.part == 'yard.lantern.off'),
      isTrue,
    );
    expect(
      garden
          .facesForObject(meditation)
          .any((f) => f.part == 'yard.lantern.glass'),
      isTrue,
    );
    final restored = CafeSpace.decode(space.encode());
    expect(restored.state(pond), isFalse);
    expect(restored.state(meditation), isTrue);
  });
  test(
    'Legacy v1 layouts retain poses and defaults; v2 item states are independent',
    () {
      final old = const CafeSpace(
        poses: {'shared': CafePose(x: .12, turn: .08)},
        cushion: 2,
        mug: 1,
        pot: 2,
        bookOpen: false,
        cupFull: false,
      ).toJson()..['version'] = 1;
      for (final key in ['finishes', 'accents', 'states', 'lights']) {
        old.remove(key);
      }
      final migrated = CafeSpace.decode(jsonEncode(old));
      final controller = CafeViewController(space: migrated);
      addTearDown(controller.dispose);
      expect(controller.applySpace(migrated), isNull);
      expect(migrated.pose('shared').x, .12);
      expect(migrated.bookOpen, isFalse);
      final next = migrated
          .withFinish('shared.cup', 2)
          .withFinish('desk.window.cup', 0)
          .withState('quiet.book', false)
          .withAccent('shared.chair.right.1', 1)
          .withLight('lamp.0.0_0.68', .5);
      final reopened = CafeSpace.decode(next.encode());
      expect(reopened.finish('shared.cup'), 2);
      expect(reopened.finish('desk.window.cup'), 0);
      expect(reopened.state('quiet.book'), isFalse);
      expect(reopened.states.containsKey('desk.window.book'), isFalse);
      final reset = reopened.resetItem('shared.cup');
      expect(reset.finishes.containsKey('shared.cup'), isFalse);
      expect(reset.cupFull, isTrue);
      expect(reset.finish('desk.window.cup'), 0);
      expect(reset.state('quiet.book'), isFalse);
      final broken = {...old}..remove('poses');
      expect(() => CafeSpace.decode(jsonEncode(broken)), throwsFormatException);
      for (final entry in [
        {
          'finishes': {'shared.cup': 9},
        },
        {
          'states': {'shared.cup': 1},
        },
        {
          'lights': {'lamp.0.0_0.68': 0},
        },
      ]) {
        expect(
          () => CafeSpace.decode(jsonEncode({...next.toJson(), ...entry})),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'Tables carry their own props; chair edits preserve sibling positions and seated view',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      final oldCup = c.world.objects['shared.cup']!.pivot;
      final oldDesk = c.world.targetDesk(CafeSeat.shared);
      final oldChair = c.world.objects['shared.chair.right.1']!.pivot;
      expect(
        c.applySpace(
          c.space.copy(poses: const {'shared.table': CafePose(z: .15)}),
        ),
        isNull,
      );
      expect(
        c.world.objects['shared.cup']!.pivot.z,
        closeTo(oldCup.z + .15, 1e-8),
      );
      expect(
        c.world.targetDesk(CafeSeat.shared).z,
        closeTo(oldDesk.z + .15, 1e-8),
      );
      expect(
        (c.world.objects['shared.chair.right.1']!.pivot - oldChair).length,
        0,
      );
      expect(
        c.applySpace(
          c.space.copy(
            poses: {
              ...c.space.poses,
              'shared.chair.right.1': const CafePose(x: .12, turn: -.12),
            },
          ),
        ),
        isNull,
      );
      expect(c.visitChair('shared.chair.right.1'), isTrue);
      c.updateCamera(c.destination!);
      c.finishTravel();
      final chair = c.world.objects['shared.chair.right.1']!;
      expect(c.activeChairId, chair.id);
      expect(c.camera.position.x, closeTo(chair.pivot.x, 1e-8));
      expect(c.camera.yaw, closeTo(chair.yaw, 1e-8));
      c.stand();
      expect(c.world.canStand(c.destination!.position), isTrue);
      expect(c.activeChairId, isNull);
      final saved = c.space.encode();
      expect(
        c.applySpace(
          c.space.copy(
            poses: {
              ...c.space.poses,
              'shared.chair.right.1': const CafePose(x: -.65),
            },
          ),
        ),
        isNotNull,
      );
      expect(c.space.encode(), saved);
    },
  );

  test('Support checks include object edges, overlaps and parent rotation', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    expect(
      c.applySpace(
        c.space.copy(poses: const {'shared.cup': CafePose(x: -.27)}),
      ),
      isNull,
    );
    final saved = c.space.encode();
    expect(
      c.applySpace(
        c.space.copy(poses: const {'shared.cup': CafePose(x: -.30)}),
      ),
      isNotNull,
    );
    expect(c.space.encode(), saved);
    expect(
      c.applySpace(
        c.space.copy(poses: const {'shared.cup': CafePose(x: .44, z: .57)}),
      ),
      isNotNull,
    );
    expect(
      c.applySpace(
        const CafeSpace(
          poses: {'shared': CafePose(x: .2, z: .1, turn: math.pi / 12)},
        ),
      ),
      isNull,
    );
    final old = c.world.objects['shared.cup']!.pivot;
    final point = old + const CafePoint(.025, 0, -.025);
    expect(c.applySpace(c.world.placed('shared.cup', point)), isNull);
    expect(
      (c.world.objects['shared.cup']!.pivot - point).length,
      lessThan(1e-8),
    );
  });

  test(
    'Primary garden plants have persistent volumetric meshes and safe placement',
    () {
      final world = CafeWorld(courtyard: true);
      expect(world.validateLayout(), isNull);
      final trees = world.objects.values
          .where((o) => o.id.startsWith('garden.tree.'))
          .toList();
      expect(trees.length, 2);
      for (final item in trees) {
        final vertices = world.faces
            .where((f) => f.objectId == item.id)
            .expand((f) => f.points)
            .toList();
        expect(vertices.length, greaterThan(1000));
        expect(
          vertices.map((p) => p.x).reduce(math.max) -
              vertices.map((p) => p.x).reduce(math.min),
          greaterThan(.6),
        );
        expect(
          vertices.map((p) => p.z).reduce(math.max) -
              vertices.map((p) => p.z).reduce(math.min),
          greaterThan(.6),
        );
      }
      final treeId = trees.first.id;
      final originalColors = world.faces
          .where((f) => f.objectId == treeId)
          .map((f) => f.color)
          .toSet();
      for (final finish in [1, 2]) {
        final changed = CafeWorld(
          courtyard: true,
          space: const CafeSpace().withFinish(treeId, finish),
        );
        final changedColors = changed.faces
            .where((f) => f.objectId == treeId)
            .map((f) => f.color)
            .toSet();
        expect(
          changedColors,
          isNot(unorderedEquals(originalColors)),
          reason:
              'Leaf presets must change the palette, not shuffle the same colors.',
        );
      }
      final pink = world.objects.values.firstWhere(
        (o) => o.id.startsWith('garden.flowers.') && o.defaultFinish == 1,
      );
      final ivory = CafeWorld(
        courtyard: true,
        space: const CafeSpace().withFinish(pink.id, 0),
      );
      expect(
        ivory.faces
            .where((f) => f.objectId == pink.id)
            .map((f) => f.color)
            .toList(),
        isNot(
          orderedEquals(
            world.faces
                .where((f) => f.objectId == pink.id)
                .map((f) => f.color)
                .toList(),
          ),
        ),
      );
      final valid = CafeWorld(
        courtyard: true,
        space: const CafeSpace(
          poses: {'garden.tree.18': CafePose(x: .1, z: -.1)},
        ),
      );
      expect(valid.validateLayout(), isNull);
      final invalid = CafeWorld(
        courtyard: true,
        space: const CafeSpace(
          poses: {'garden.tree.18': CafePose(x: 1.5, z: 1.5)},
        ),
      );
      expect(invalid.validateLayout(), isNotNull);
    },
  );

  test('Window desk props keep their shapes, picks and saved settings', () {
    const vase = 'desk.window.vase';
    const lamp = 'lamp.desk.window';
    const pen = 'desk.window.pen';
    const cup = 'desk.window.cup';
    const size = Size(390, 844);
    final desk = CafeViewController(
      seat: CafeSeat.window,
      focusWindowDesk: true,
      reducedDetail: true,
    );
    addTearDown(desk.dispose);
    final world = desk.world;
    expect(world.validateLayout(), isNull);
    final camera = desk.viewCamera;
    final plant = world.objects[vase]!;
    expect(plant.type, CafeItemType.vase);
    expect(world.objects[CafeWorld.windowFloorPlant]!.type, CafeItemType.plant);
    final floorPlant = world.objects[CafeWorld.windowFloorPlant]!;
    final table = world.objects['desk.window.table']!.footprint!;
    final tallLeaves = world
        .facesForObject(floorPlant.id)
        .expand((face) => face.points)
        .where((point) => point.y >= .75);
    expect(tallLeaves, isNotEmpty);
    for (final point in tallLeaves) {
      expect(table.contains(Offset(point.x, point.z)), isFalse);
    }
    expect(floorPlant.pivot.y, 0);
    final observer = CafeCamera(
      position: floorPlant.pivot + const CafePoint(1.08, .56, 0),
      yaw: -math.pi / 2,
      pitch: -.36,
    );
    final potPoint = CafeRenderer.project(
      floorPlant.pivot + const CafePoint(0, .14, 0),
      observer,
      size,
    )!;
    expect(
      CafeRenderer.pick(potPoint, observer, size, world)?.objectId,
      floorPlant.id,
    );
    final card = world.objects['ritual.window.today']!,
        stand = world.objects[lamp]!;
    expect((card.pivot - stand.pivot).length, greaterThan(.30));
    expect(card.footprint!.height, lessThan(.26));
    final handle = world.faces.where(
      (f) => f.objectId == cup && f.part == 'vessel.handle',
    );
    expect(handle, isNotEmpty);
    for (final face in handle) {
      for (final point in face.points) {
        final delta = point - world.objects[cup]!.pivot;
        final cavity =
            .049 * (.87 - ((.102 - delta.y) / .067).clamp(0, 1) * .22);
        expect(delta.x, greaterThan(cavity));
      }
    }
    expect(plant.footprint!.width, lessThan(.10));

    for (final (id, part) in [
      (vase, 'vase.glaze'),
      (lamp, 'lamp.shade'),
      (pen, 'pen.nib'),
      (cup, 'vessel'),
    ]) {
      final pickPoints = world.faces
          .where((f) => f.objectId == id && f.part == part)
          .map((f) => CafeRenderer.project(f.center, camera, size))
          .whereType<Offset>()
          .where((p) => (Offset.zero & size).deflate(16).contains(p));
      expect(
        pickPoints.any(
          (p) => CafeRenderer.pick(p, camera, size, world)?.objectId == id,
        ),
        isTrue,
        reason: part,
      );
    }

    final room = const CafeSpace()
        .withState(vase, false)
        .withState(lamp, false)
        .copy(poses: {vase: const CafePose()});
    final saved = CafeWorld(space: room, reducedDetail: true);
    expect(saved.validateLayout(), isNull);
    expect(
      (saved.objects[vase]!.pivot - world.objects[vase]!.pivot).length,
      greaterThan(.09),
    );
    expect(
      saved.faces.where((f) => f.part == 'vase.leaf' && f.objectId == vase),
      isEmpty,
    );
    expect(saved.pendantGains.where((gain) => gain == 0), hasLength(1));
    final changed = CafeWorld(
      space: const CafeSpace()
          .withAccent(vase, 2)
          .withAccent(CafeWorld.windowFloorPlant, 2),
      deskBookmark: true,
      reducedDetail: true,
    );
    int leafCount(CafeWorld w, String id) =>
        w.faces.where((f) => f.objectId == id).length;
    expect(
      leafCount(changed, CafeWorld.windowFloorPlant),
      isNot(leafCount(world, CafeWorld.windowFloorPlant)),
    );
    expect(leafCount(changed, vase), isNot(leafCount(world, vase)));
    final tabletop = world.objects['desk.window.table']!.footprint!;
    for (final room in [world, changed]) {
      final plantPoints = room.faces
          .where((f) => f.objectId == CafeWorld.windowFloorPlant)
          .expand((f) => f.points);
      expect(
        plantPoints.where(
          (p) => p.y > .02 && p.y < .80 && tabletop.contains(Offset(p.x, p.z)),
        ),
        isEmpty,
      );
    }
    expect(
      changed.faces.any(
        (f) => f.objectId == 'desk.window.book' && f.part == 'ritual.print',
      ),
      isTrue,
    );
  });

  test('Desk tools retain their separate ink choice and placement', () {
    const id = 'desk.window.pen';
    const pose = CafePose(x: .025, z: -.59);
    final space = CafeSpace.decode(
      const CafeSpace(
        poses: {id: pose},
      ).withDeskPen(CafeDeskPen.ballpoint).encode(),
    );
    final room = CafeWorld(space: space, deskInk: 2);
    expect(space.deskPen, CafeDeskPen.ballpoint);
    expect(space.pose(id).x, pose.x);
    expect(space.pose(id).z, pose.z);
    expect(room.deskInk, 2);
    expect(
      room.faces.any((f) => f.objectId == id && f.part == 'pen.ballpoint'),
      isTrue,
    );
    final pencil = CafeWorld(space: space.withDeskPen(CafeDeskPen.pencil));
    expect(pencil.objects[id]!.label, contains('연필'));
    expect(
      pencil.faces.where((f) => f.objectId == id && f.part == 'pen.nib'),
      isEmpty,
    );
  });

  test(
    'Shelf books, counter tools, lamps and props are picked by their own ID',
    () {
      final world = CafeWorld();
      const deskBook = 'desk.window.sourceBook';
      expect(world.objects[deskBook]?.type, CafeItemType.volume);
      expect(
        world.objects.values
            .where((o) => o.type == CafeItemType.volume && o.id != deskBook)
            .length,
        34,
      );
      expect(world.objects['counter.machine.cup.0']!.parent, 'counter.machine');
      expect(world.objects['shared.stack']!.defaultFinish, 1);
      expect(world.objects['shelf.stack.-2.25_0']!.defaultFinish, 1);
      final ivoryStack = CafeWorld(
        space: const CafeSpace().withFinish('shared.stack', 0),
      );
      final topCover = ivoryStack.faces
          .where(
            (f) =>
                f.objectId == 'shared.stack' &&
                f.normal.y > .99 &&
                f.center.y > .81 &&
                f.center.y < .82,
          )
          .toList();
      expect(topCover, isNotEmpty);
      expect(topCover.every((f) => f.color == CafeWorld.cream), isTrue);

      expect(
        world.faces
            .where((f) => f.objectId == 'shelf.stack.-2.25_0')
            .every((f) => f.target == CafeTarget.recommendations),
        isTrue,
      );
      expect(
        world.faces
            .where((f) => f.objectId == 'shelf.stack.0.3_0')
            .every((f) => f.target == CafeTarget.bookshelf),
        isTrue,
      );
      for (final id in [
        'shelf.stack.-2.25_0',
        'shelf.stack.0.3_0',
        'counter.machine',
        'counter.grinder',
        'counter.carafe',
        'counter.linen',
        'shared.runner',
        'quiet.chair',
      ]) {
        expect(world.faces.any((f) => f.objectId == id), isTrue, reason: id);
      }
      final p = world.objects['shared.cup']!.pivot;
      final camera = CafeCamera(
        position: p + const CafePoint(0, .55, .20),
        pitch: -1.20,
      );
      expect(
        CafeRenderer.pick(
          const Offset(200, 200),
          camera,
          const Size(400, 400),
          world,
        )?.objectId,
        'shared.cup',
      );
      final id = world.objects.values
          .firstWhere((o) => o.type == CafeItemType.lamp)
          .id;
      final on = CafeWorld(),
          off = CafeWorld(space: const CafeSpace().withState(id, false));
      expect(off.pendantGains.where((g) => g == 0).length, 1);
      expect(on.pendantGains.skip(1), off.pendantGains.skip(1));
      expect(
        off.lightFaces(CafeCamera.entrance).length,
        lessThan(on.lightFaces(CafeCamera.entrance).length),
      );
    },
  );
}
