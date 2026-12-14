import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:writing_human/cafe/cafe_avatar.dart';
import 'package:writing_human/cafe/cafe_body.dart';
import 'package:writing_human/cafe/cafe_camera.dart';
import 'package:writing_human/cafe/cafe_recorded_motion.dart';
import 'package:writing_human/cafe/cafe_space.dart';
import 'package:writing_human/cafe/cafe_view_controller.dart';
import 'package:writing_human/cafe/cafe_world.dart';
import 'package:writing_human/cafe/cafe_walk.dart';
import 'package:writing_human/cafe/cafe_visit.dart';

void main() {
  test('Walking samples retain distinct wrists and measured corner motion', () {
    final wrist = CafeRecordedMotion.wrist(.25, 1);
    expect(wrist, isNot(closeTo(CafeRecordedMotion.wrist(.75, -1), .003)));
    for (final direction in [-1, 1]) {
      final c = CafeViewController()..bodyYaw = 0;
      addTearDown(c.dispose);
      for (var frame = 0; frame < 5; frame++) {
        c.advanceCamera(
          CafeCamera(
            position: c.camera.position + CafePoint(.04 * direction, 0, 0),
          ),
          dt: .06,
          walking: true,
        );
      }
      final sampled = CafeRecordedMotion.turn(direction, 5 * .06 / .72);
      expect(c.avatar.turn.shoulderYaw, closeTo(sampled.shoulderYaw, 1e-10));
      expect(c.avatar.turn.sway, closeTo(sampled.sway, 1e-10));
      expect(sampled.shoulderYaw.abs(), greaterThan(.01));
    }
  });

  test(
    'Walking palms swing opposite the forward foot at both heel strikes',
    () {
      for (final phase in [0.0, math.pi]) {
        final actor = CafeAvatar(
          eye: const CafeCamera(position: CafePoint(0, 1.62, 0)),
          yaw: 0,
          phase: phase,
          stride: 1,
        );
        double palmZ(double side) {
          final points = actor.faces
              .where((face) => face.part == 'hand')
              .expand((face) => face.points)
              .where((point) => point.x * side > 0)
              .toList();
          return points.map((p) => p.z).reduce((a, b) => a + b) / points.length;
        }

        final frontSide = phase == 0 ? 1.0 : -1.0;
        expect(actor.skeleton.legs[frontSide > 0 ? 1 : 0].ankle.z, lessThan(0));
        expect(
          palmZ(frontSide) - palmZ(-frontSide),
          // The fuller free-arm swing keeps the palms roughly ten centimeters
          // apart in depth, without reaching away from the torso.
          inInclusiveRange(.07, .11),
        );
      }
    },
  );
  test(
    'Chest and hem turn separately while the head stays joined and steadier',
    () {
      const nape = CafePoint(0, .903, .004), up = CafePoint(0, 1, 0);
      const across = CafePoint(1, 0, 0), hem = CafePoint(.12, .48, .07);
      for (final character in CafeCharacter.values) {
        var headRoll = 0.0, chestRoll = 0.0, twist = 0.0;
        CafePoint? lastTilt;
        for (var i = 0; i <= 120; i++) {
          final rig = CafeAvatar(
            eye: CafeCamera.entrance,
            yaw: 0,
            character: character,
            stride: 1,
            phase: i / 120 * 2 * math.pi,
          ).skeleton;
          expect(
            (rig.headPoint(nape) - rig.torsoPoint(nape)).length,
            lessThan(1e-9),
          );
          final tilt = rig.headNormal(up);
          headRoll += tilt.x * tilt.x;
          final chest = rig.torsoNormal(up);
          chestRoll += chest.x * chest.x;
          final waist = rig.clothNormal(hem, across);
          twist = math.max(twist, (waist - rig.torsoNormal(across)).length);
          if (lastTilt != null) {
            expect((tilt - lastTilt).length, lessThan(.013));
          }
          lastTilt = tilt;
        }
        expect(twist, greaterThan(.075));
        expect(headRoll, greaterThan(.001));
        expect(headRoll, lessThan(chestRoll));
        for (final y in [1.62, 1.18]) {
          final rest = CafeAvatar(
            eye: CafeCamera(position: CafePoint(0, y, 0)),
            yaw: 0,
            character: character,
          ).skeleton;
          expect(
            (rest.headNormal(up) - rest.torsoNormal(up)).length,
            lessThan(1e-9),
          );
          expect(
            (rest.clothPoint(hem) - rest.torsoPoint(hem)).length,
            lessThan(1e-9),
          );
        }
      }
    },
  );

  test('A planted shoe holds its world position through a steady step', () {
    const revolution = 2 * math.pi;
    CafePoint ankle(double cycle, double gaitLength) {
      final a = CafeAvatar(
        eye: CafeCamera(position: CafePoint(0, 1.62, -cycle * gaitLength)),
        yaw: 0,
        phase: cycle * revolution,
        stride: 1,
        gaitLength: gaitLength,
      );
      return a.origin + a.skeleton.legs[1].ankle;
    }

    for (final length in [
      CafeBody.gaitLength,
      CafeBody.destinationGaitLength(CafeBody.destinationSpeed),
    ]) {
      expect(ankle(.19, length).z, closeTo(ankle(.39, length).z, .002));
    }
  });

  test('Swing joins the ground with continuous foot and hip velocity', () {
    CafeAvatar actor(double cycle) => CafeAvatar(
      eye: CafeCamera(
        position: CafePoint(0, 1.62, -cycle * CafeBody.gaitLength),
      ),
      yaw: 0,
      phase: cycle * 2 * math.pi,
      stride: 1,
    );
    CafePoint foot(double cycle, int index) {
      final pose = actor(cycle);
      return pose.origin + pose.skeleton.legs[index].ankle;
    }

    const step = .0004;
    for (final side in [-1.0, 1.0]) {
      final index = side < 0 ? 0 : 1;
      final offset = side < 0 ? .5 : 0.0;
      final stance = CafeRecordedMotion.stanceEnd(side);
      for (final boundary in [stance + offset, 1.0 + offset]) {
        final center = foot(boundary, index);
        final incoming = (center - foot(boundary - step, index)) * (1 / step);
        final outgoing = (foot(boundary + step, index) - center) * (1 / step);
        expect((incoming - outgoing).length, lessThan(.018));
      }
      for (var i = 0; i < 100; i++) {
        final t = offset + stance + (1 - stance) * i / 100;
        final speed = (foot(t + step, index).z - foot(t, index).z).abs() / step;
        expect(speed / CafeBody.gaitLength, lessThan(3.4));
      }
    }
    expect(
      CafeRecordedMotion.stanceEnd(-1),
      lessThan(CafeRecordedMotion.stanceEnd(1)),
    );
    expect(
      (CafeRecordedMotion.swingTravel(-1, .62) -
              CafeRecordedMotion.swingTravel(1, .62))
          .abs(),
      greaterThan(.003),
    );
    expect(actor(.26).skeleton.sway, greaterThan(.008));
    expect(actor(.76).skeleton.sway, lessThan(-.008));

    double hip(double cycle) => actor(cycle).skeleton.legs[1].hip.y;
    for (var i = 1; i < 400; i++) {
      final t = i / 400;
      expect(
        (hip(t - step) - 2 * hip(t) + hip(t + step)).abs(),
        lessThan(.00002),
      );
    }
  });

  test('Small steps keep both knees softly bent on the floor and in swing', () {
    for (final barefoot in [false, true]) {
      var deepestBend = 0.0;
      for (var i = 0; i < 200; i++) {
        final avatar = CafeAvatar(
          eye: const CafeCamera(position: CafePoint(0, 1.62, 0)),
          yaw: 0,
          phase: 2 * math.pi * i / 200,
          stride: 1,
          barefoot: barefoot,
        );
        final [left, right] = avatar.skeleton.legs;
        expect(right.ankle.x - left.ankle.x, closeTo(.146, .002));
        expect(
          (right.ankle.z - left.ankle.z).abs(),
          lessThan(CafeBody.gaitLength / 2),
        );
        for (final leg in [left, right]) {
          final thigh = (leg.knee - leg.hip).normalized;
          final shin = (leg.ankle - leg.knee).normalized;
          final angle = math.acos(thigh.dot(shin).clamp(-1.0, 1.0));
          deepestBend = math.max(deepestBend, angle);
        }
      }
      expect(
        deepestBend * 180 / math.pi,
        lessThan(40),
        reason: 'barefoot=$barefoot',
      );
    }
  });

  test('The body turns toward a new path during the first slow steps', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    final opposite = c.actorCamera.forward * -.004;
    for (var i = 0; i < 3; i++) {
      c.advanceCamera(
        CafeCamera(position: c.camera.position + opposite),
        dt: .1,
        walking: true,
      );
    }
    expect(c.actorCamera.forward.dot(opposite), greaterThan(0));
  });

  test(
    'Support contact stays on the floor as the walking direction curves',
    () {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.updateCamera(const CafeCamera(position: CafePoint(0, 1.62, 0)));
      CafePoint? previous;
      double? plantedYaw;
      var samples = 0;
      for (var i = 0; i < 150; i++) {
        final yaw = i * .005;
        c.advanceCamera(
          CafeCamera(
            position:
                c.camera.position +
                CafePoint(math.sin(yaw), 0, -math.cos(yaw)) *
                    (CafeBody.walkSpeed / 60),
          ),
          dt: 1 / 60,
          walking: true,
        );
        final phase = c.walkPhase / (2 * math.pi) % 1;
        if (c.walkPhase < 2 * math.pi || phase < .12 || phase > .46) {
          previous = null;
          plantedYaw = null;
          continue;
        }
        final contact = c.avatar.skeleton.groundContact(1);
        final shoeYaw = c.bodyYaw + c.avatar.skeleton.legs[1].yaw;
        if (previous != null) {
          expect((contact - previous).length, lessThan(.0001));
          expect(shoeYaw, closeTo(plantedYaw!, .0001));
          samples++;
        }
        previous = contact;
        plantedYaw = shoeYaw;
      }
      expect(samples, greaterThan(25));
    },
  );

  test('Seated hands reach the tabletop and both feet reach the floor', () {
    final a = CafeAvatar(
      eye: const CafeCamera(position: CafePoint(0, 1.18, 0)),
      yaw: 0,
    );
    final hand = a.faces
        .where((f) => {'hand', 'finger', 'thumb'}.contains(f.part))
        .expand((f) => f.points);
    expect(hand.map((p) => p.y).reduce(math.min), greaterThan(.7525));
    expect(hand.map((p) => p.y).reduce(math.max), lessThan(.82));
    for (final side in [-1, 1]) {
      final palm = hand.where((p) => p.x * side > 0).toList();
      expect(palm.map((p) => p.z).reduce(math.min), lessThan(-.445));
      final sole = a.faces
          .where((f) => f.part == 'shoe.sole')
          .expand((f) => f.points)
          .where((p) => p.x * side > 0);
      expect(sole.map((p) => p.y).reduce(math.min), inInclusiveRange(0, .009));
    }
  });
  test('Resting transitions fold and rise in place before walking away', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.visit(CafeTarget.courtyard);
    c.updateCamera(c.destination!);
    c.finishTravel();
    c.visit(CafeTarget.meditation);
    void check(List<CafeCamera> route) {
      for (var i = 1; i < route.length; i++) {
        final delta = route[i].position - route[i - 1].position;
        if (delta.y.abs() > .01) {
          expect(CafePoint(delta.x, 0, delta.z).length, lessThan(1e-8));
        }
      }
    }

    check(cafeWalkRoute([c.camera, ...c.journey], c.world));
    c.updateCamera(c.destination!);
    c.finishTravel();
    c.look(1.0, 0);
    final yaw = c.bodyYaw;
    c.stand();
    final route = cafeWalkRoute([c.camera, ...c.journey], c.world);
    check(route);
    expect(route[1].position.y, 1.62);
    c.advanceCamera(
      CafeCamera.interpolate(route[0], route[1], .4),
      dt: .1,
      walking: false,
    );
    expect(c.bodyYaw, yaw);
  });
  test(
    'Compact steps still keep fixed bones throughout folding and every footfall',
    () {
      expect(
        CafeBody.walkSpeed / CafeBody.gaitLength * 120,
        inInclusiveRange(133, 137),
      );
      expect(
        CafeBody.strollSpeed / CafeBody.gaitLength * 120,
        inInclusiveRange(120, 124),
      );
      for (var i = 0; i <= 30; i++) {
        final fold = i / 30;
        for (var j = 0; j < 12; j++) {
          final a = CafeAvatar(
            eye: CafeCamera(position: CafePoint(0, 1.62 - fold * .84, 0)),
            yaw: 0,
            phase: j * math.pi / 6,
            stride: 1 - fold,
            meditation: fold,
          );
          for (final leg in a.skeleton.legs) {
            expect(
              (leg.knee - leg.hip).length,
              closeTo(CafeSkeleton.thigh, 1e-5),
            );
            expect(
              (leg.ankle - leg.knee).length,
              closeTo(CafeSkeleton.shin, 1e-5),
            );
            expect(leg.knee.isFinite && leg.ankle.isFinite, isTrue);
          }
        }
      }
    },
  );

  test(
    'Meditation crosses both shins and grounds the outer edges of both feet',
    () {
      final a = CafeAvatar(
        eye: const CafeCamera(position: CafePoint(0, .78, 0)),
        yaw: 0,
        meditation: 1,
      );
      final left = a.skeleton.legs[0], right = a.skeleton.legs[1];
      expect(left.knee.x, lessThan(-.10));
      expect(right.knee.x, greaterThan(.11));
      expect(left.ankle.x, greaterThan(.065));
      expect(right.ankle.x, lessThan(-.065));
      expect(math.max(left.ankle.y, right.ankle.y), lessThan(.115));
      expect((left.ankle.z - right.ankle.z).abs(), greaterThan(.10));
      var gap = double.infinity;
      for (var i = 1; i < 10; i++) {
        for (var j = 1; j < 10; j++) {
          gap = math.min(
            gap,
            (CafePoint.lerp(left.knee, left.ankle, i / 10) -
                    CafePoint.lerp(right.knee, right.ankle, j / 10))
                .length,
          );
        }
      }
      expect(gap, greaterThan(.073));
      expect(left.yaw, greaterThan(1));
      expect(right.yaw, lessThan(-1));
      expect(left.roll, greaterThan(.75));
      expect(right.roll, lessThan(-.75));
      final feet = a.faces.where((f) => f.part == 'foot').toList();
      final first = feet.take(feet.length ~/ 2).expand((f) => f.points);
      final second = feet.skip(feet.length ~/ 2).expand((f) => f.points);
      for (final foot in [first, second]) {
        expect(
          foot.map((p) => p.y).reduce(math.min),
          closeTo(CafeBody.meditationMatTop, .006),
        );
      }
      final yard = CafeWorld(courtyard: true);
      final cushion = yard.faces.where(
        (f) => f.target == CafeTarget.meditation,
      );
      expect(cushion, isNotEmpty);
      expect(cushion.every((face) => face.surface == CafeSurface.cord), isTrue);
      expect(
        cushion.expand((f) => f.points).map((p) => p.y).reduce(math.max),
        closeTo(CafeBody.meditationMatTop, 1e-8),
      );
      for (final character in CafeCharacter.values) {
        final avatar = CafeAvatar(
          character: character,
          eye: CafeCamera.meditation,
          yaw: CafeCamera.meditation.yaw,
          meditation: 1,
        );
        final legs = avatar.faces
            .where((f) => f.part == 'trousers')
            .expand((f) => f.points);
        expect(
          legs.map((p) => p.y).reduce(math.min),
          closeTo(CafeBody.meditationMatTop, .013),
        );
      }
      // Check the rendered soles, not just their joint targets. The front foot
      // must end before the rear one starts, including the rounded edges.
      final frontEnd = first.map((p) => p.z).reduce(math.max);
      final rearStart = second.map((p) => p.z).reduce(math.min);
      expect(rearStart - frontEnd, greaterThan(.02));
    },
  );

  test('A moderate double-support stop keeps both feet at their contacts', () {
    for (final trailingRight in [false, true]) {
      final c = CafeViewController();
      addTearDown(c.dispose);
      // Check both heel strikes at a moderate gait. A wide split has its
      // own recovery-step check below.
      final cycle = trailingRight ? .53 : .03;
      final distance = cycle * CafeBody.gaitLength;
      c.advanceCamera(
        CafeCamera(position: c.camera.position + CafePoint(0, 0, -distance)),
        dt: math.max(.2, distance / .24),
        walking: true,
      );
      c.stopWalking(smooth: true);
      final origin = c.camera.position;
      final contacts = [
        for (final side in [-1.0, 1.0]) c.avatar.skeleton.groundContact(side),
      ];
      for (final p in [.25, .5, .75, 1.0]) {
        c.advanceSettle(p);
        for (final (i, side) in [-1.0, 1.0].indexed) {
          expect(
            (c.avatar.skeleton.groundContact(side) - contacts[i]).length,
            lessThan(.00001),
          );
        }
      }
      expect(c.avatar.stride, 0);
      expect(c.camera.position, same(origin));
      expect(c.settling, isFalse);
    }
  });

  test('Repeated stops and resumed steps preserve both displayed feet', () {
    for (final progress in [.2, .46, .69, .9]) {
      final c = CafeViewController();
      addTearDown(c.dispose);
      c.advanceCamera(
        CafeCamera(position: c.camera.position + const CafePoint(0, 0, -.32)),
        dt: .5,
        walking: true,
      );
      c.stopWalking(smooth: true);
      c.advanceSettle(progress);
      final before = c.avatar.skeleton.steps;
      final request = c.settleRequest;

      c.stopWalking(smooth: true);
      expect(c.settleRequest, request);
      expect(c.avatar.skeleton.steps, before);

      c.advanceCamera(
        CafeCamera(position: c.camera.position + const CafePoint(.002, 0, 0)),
        dt: .016,
        walking: true,
      );
      expect(c.settling, isFalse);
      final after = c.avatar.skeleton.steps;
      for (final (old, current) in [
        (before.left, after.left),
        (before.right, after.right),
      ]) {
        expect(current.z, closeTo(old.z, .003));
        expect(current.lift, closeTo(old.lift, .003));
        expect(current.pitch, closeTo(old.pitch, .003));
      }

      c.stopWalking(smooth: true);
      expect(c.avatar.skeleton.steps, after);
      c.advanceSettle(1);
      final rest = c.avatar.skeleton.steps;
      expect(rest.left.lift + rest.right.lift, 0);
      expect((rest.left.z - rest.right.z).abs(), greaterThan(.01));
      c.stopWalking(smooth: true);
      expect(c.avatar.skeleton.steps, rest);
    }
  });

  test('Stopping lands the airborne foot before the other foot moves', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.advanceCamera(
      CafeCamera(position: c.camera.position + const CafePoint(0, 0, -.22)),
      dt: .5,
      walking: true,
    );
    for (var i = 0; i <= 64; i++) {
      c.advanceCamera(
        CafeCamera(position: c.camera.position + const CafePoint(0, 0, -.006)),
        dt: .012,
        walking: true,
      );
      if (c.avatar.skeleton.steps.right.lift > .008) break;
    }
    expect(c.avatar.skeleton.steps.right.lift, greaterThan(.008));
    c.stopWalking(smooth: true);
    final left = c.avatar.skeleton.groundContact(-1);
    for (final p in [.35, .54, .75]) {
      c.advanceSettle(p);
      expect(
        (c.avatar.skeleton.groundContact(-1) - left).length,
        lessThan(.00001),
      );
    }
    expect(c.avatar.skeleton.steps.right.lift, closeTo(0, 1e-10));
    c.advanceSettle(1);
    expect(c.avatar.skeleton.steps.left.lift, 0);
    expect(c.avatar.skeleton.steps.right.lift, 0);
  });

  test('A wide last stride settles into a flat, closer standing stance', () {
    const CafeStepPair stride = (
      left: (x: -.073, z: -.14, lift: 0, pitch: 0, yaw: 0),
      right: (x: .073, z: .14, lift: 0, pitch: 0, yaw: 0),
    );
    CafeStepPair at(double progress) => CafeAvatar(
      eye: CafeCamera.entrance,
      yaw: CafeCamera.entrance.yaw,
      settleFrom: 1,
      settleProgress: progress,
      transitionSteps: stride,
    ).skeleton.steps;
    expect(at(0), stride);
    expect(at(.7).left, stride.left);
    expect(at(.84).right.lift, greaterThan(0));
    final standing = at(1);
    expect(standing.left, stride.left);
    expect(standing.right.lift, 0);
    expect(standing.right.pitch, 0);
    expect(standing.right.z - standing.left.z, closeTo(.085, .0001));
  });

  test('Leaving a walking segment keeps its pose for the first frame', () {
    final c = CafeViewController();
    addTearDown(c.dispose);
    c.advanceCamera(
      CafeCamera(position: c.camera.position + const CafePoint(0, 0, -.22)),
      dt: .5,
      walking: true,
    );
    final before = c.avatar.skeleton.steps;
    final stride = c.avatar.stride;

    c.advanceCamera(c.camera, dt: .016, walking: false);

    expect(c.settling, isTrue);
    expect(c.avatar.skeleton.steps, before);
    expect(c.avatar.stride, stride);
  });

  test(
    'Touch keeps a lamp grounded; a chair moves only after hand contact',
    () {
      final w = CafeWorld();
      final lamp = w.objects.values.firstWhere(
        (o) => o.type == CafeItemType.lamp,
      );
      final chair = w.objects.values.firstWhere(
        (o) => o.type == CafeItemType.chair,
      );
      const eye = CafeCamera(position: CafePoint(0, 1.62, 0));
      CafePoint corner(String id, CafeUseFrame? frame) => w
          .presentedFaces(eye, frame, thirdPerson: true)
          .firstWhere((f) => f.objectId == id && f.color.a > .99)
          .points
          .first;
      final fixed = corner(lamp.id, null);
      expect(
        (corner(
                  lamp.id,
                  CafeUseFrame(lamp.id, CafeUseKind.touch, progress: .5),
                ) -
                fixed)
            .length,
        lessThan(1e-8),
      );
      final before = corner(chair.id, null);
      expect(
        (corner(
                  chair.id,
                  CafeUseFrame(chair.id, CafeUseKind.pull, progress: .1),
                ) -
                before)
            .length,
        lessThan(1e-8),
      );
      expect(
        (corner(
                  chair.id,
                  CafeUseFrame(chair.id, CafeUseKind.pull, progress: .9),
                ) -
                before)
            .length,
        closeTo(.06, 1e-8),
      );
    },
  );

  test(
    'A prop stays on its support until reach and grip; release follows placement',
    () {
      const id = 'shared.cup';
      for (final p in [0.0, .10, .20, .30]) {
        final frame = CafeUseFrame(id, CafeUseKind.pickUp, progress: p);
        expect(cafePropLift(frame), 0);
      }
      expect(
        cafeHandReach(
          const CafeUseFrame(id, CafeUseKind.pickUp, progress: .30),
        ),
        closeTo(1, 1e-9),
      );
      expect(
        cafeGrip(const CafeUseFrame(id, CafeUseKind.pickUp, progress: .30)),
        closeTo(1, 1e-9),
      );
      const placed = CafeUseFrame(
        id,
        CafeUseKind.putDown,
        held: true,
        progress: .85,
      );
      expect(cafePropLift(placed), 0);
      expect(cafeGrip(placed), 1);
    },
  );
}
