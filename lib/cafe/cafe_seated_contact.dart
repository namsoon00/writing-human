part of 'cafe_world.dart';

/// A contact carries the orientation of the actual moving prop as well as its
/// position. Reach and finger closure are independent so a hand can approach
/// an object open, close around it, and let go after it has been put down.
enum CafeDeskGrip { rest, handle, cup, pinch, support }

class CafeHandContact {
  const CafeHandContact(
    this.point,
    this.normal,
    this.direction,
    this.reach,
    this.grip,
    this.style,
  );
  final CafePoint point, normal, direction;
  final double reach, grip;
  final CafeDeskGrip style;
}

class CafeDeskContact {
  const CafeDeskContact({this.right, this.left});
  final CafeHandContact? right, left;
  double get reach => math.max(right?.reach ?? 0, left?.reach ?? 0);
}

extension CafeDeskContacts on CafeWorld {
  CafeDeskContact deskContact(CafeCamera actor, CafeUseFrame? use) {
    if (use == null) return const CafeDeskContact();
    final object = objects[use.id];
    if (object == null) return const CafeDeskContact();
    final p = use.progress;
    const up = CafePoint(0, 1, 0);
    final forward = CafePoint(math.sin(actor.yaw), 0, -math.cos(actor.yaw));
    final origin = CafePoint(actor.position.x, 0, actor.position.z);
    // Choose the reaching hand from the resting position, once per gesture.
    // A vessel moving across the person's center must never change hands.
    bool onLeft(CafePoint point) => (point - origin).dot(actor.right) < 0;
    double envelope(double arrived, double release) =>
        CafeBody.ease(p / arrived) *
        (1 - CafeBody.ease((p - release) / (1 - release)));
    double closed(double start, double end, double release, double finish) =>
        CafeBody.ease((p - start) / (end - start)) *
        (1 - CafeBody.ease((p - release) / (finish - release)));
    CafeDeskContact hands(
      bool left,
      CafeHandContact primary, [
      CafeHandContact? secondary,
    ]) => left
        ? CafeDeskContact(left: primary, right: secondary)
        : CafeDeskContact(right: primary, left: secondary);

    CafeHandContact cupGrip(
      CafePoint base,
      CafePoint cupUp,
      bool left,
      double reach,
      double grip,
    ) {
      final side = actor.right * (left ? -1 : 1);
      final radial = (side - cupUp * side.dot(cupUp)).normalized;
      final tangent =
          (forward - cupUp * forward.dot(cupUp) - radial * forward.dot(radial))
              .normalized;
      return CafeHandContact(
        base + cupUp * .035 + radial * .048,
        radial * -1,
        tangent,
        reach,
        grip,
        CafeDeskGrip.cup,
      );
    }

    switch (use.kind) {
      case CafeUseKind.fillTeapot:
      case CafeUseKind.pourDeskTea:
      case CafeUseKind.emptyDeskCup:
      case CafeUseKind.emptyTeapot:
        final water = use.kind == CafeUseKind.fillTeapot;
        final cup = use.kind == CafeUseKind.emptyDeskCup;
        final destination =
            objects[water
                ? CafeDeskTea.potId
                : use.kind == CafeUseKind.pourDeskTea
                ? CafeDeskTea.cupId
                : CafeDeskTea.wasteId];
        if (destination == null) return const CafeDeskContact();
        final pose = _teaPourMovement(actor, use, object, destination);
        final offset = water
            ? const CafePoint(-.035, .205, 0)
            : const CafePoint(-.080, .064, 0);
        final left = onLeft(object.pivot);
        final primary = cup
            ? cupGrip(
                pose.base,
                pose.rotate(up),
                left,
                envelope(.16, .91),
                closed(.10, .18, .90, .96),
              )
            : CafeHandContact(
                pose.base + pose.rotate(offset),
                pose.rotate(
                  water
                      ? const CafePoint(0, -1, 0)
                      : CafePoint(0, 0, left ? -1 : 1),
                ),
                pose.rotate(
                  water
                      ? const CafePoint(0, 0, -1)
                      : const CafePoint(-1, -.12, 0),
                ),
                envelope(.16, .91),
                closed(.10, .18, .90, .96),
                CafeDeskGrip.handle,
              );
        // The free hand follows the knob from its rest position to the lid,
        // before lifting, and remains in contact when the teapot tilts.
        final lid = water || cup
            ? null
            : CafeHandContact(
                pose.base +
                    pose.rotate(
                      const CafePoint(0, .116, 0) +
                          _CafeTeaGeometry._teaLidRest * (1 - pose.lidClose) +
                          CafePoint(
                            0,
                            .05 * math.sin(math.pi * pose.lidClose),
                            0,
                          ),
                    ),
                pose.rotate(up * -1),
                pose.rotate(CafePoint(0, 0, left ? -1 : 1)),
                envelope(.10, .96),
                closed(.06, .13, .96, .99),
                CafeDeskGrip.pinch,
              );
        return hands(left, primary, lid);
      case CafeUseKind.sipDeskTea:
        final lift = cafePropLift(use);
        final held = _deskSipPoint(actor, use, thirdPerson: true);
        final rotation =
            (actor.yaw - object.yaw + math.pi) % (2 * math.pi) - math.pi;
        CafePoint rotate(CafePoint q) => _useRotate(
          q,
          rotation * lift,
          _propPitch(actor, use, false, false, _sipTilt(use), true) * lift,
        );
        final left = onLeft(object.pivot);
        return hands(
          left,
          cupGrip(
            CafePoint.lerp(object.pivot, held, lift),
            rotate(up),
            left,
            envelope(.16, .90),
            closed(.10, .18, .89, .95),
          ),
        );
      case CafeUseKind.addTeaLeaves:
        final dish = objects[CafeDeskTea.leafDishId];
        if (dish == null) return const CafeDeskContact();
        final pose = _teaLeavesMovement(use, object.pivot, dish);
        final left = onLeft(dish.pivot);
        final lid =
            object.pivot +
            const CafePoint(0, .116, 0) +
            _useRotate(_CafeTeaGeometry._teaLidRest, object.yaw, 0) *
                pose.lidProgress +
            CafePoint(0, .079 * math.sin(math.pi * pose.lidProgress), 0);
        return hands(
          left,
          CafeHandContact(
            pose.pivot + pose.rotate(pose.toward * -.036),
            pose.rotate(up),
            pose.rotate(pose.toward),
            envelope(.16, .92),
            closed(.11, .19, .90, .97),
            CafeDeskGrip.support,
          ),
          CafeHandContact(
            lid,
            up * -1,
            forward,
            envelope(.08, .36),
            closed(.05, .10, .34, .44),
            CafeDeskGrip.pinch,
          ),
        );
      case CafeUseKind.pickUp:
      case CafeUseKind.putDown:
      case CafeUseKind.hold:
        if (object.parent == CafeWorld.penTrayId &&
            object.type == CafeItemType.pencil) {
          final pose = _deskPenMovement(actor, use, object, thirdPerson: true);
          final reach = switch (use.kind) {
            CafeUseKind.pickUp => CafeBody.ease(p / .22),
            CafeUseKind.putDown => 1 - CafeBody.ease((p - .78) / .22),
            _ => 1.0,
          };
          final grip = switch (use.kind) {
            CafeUseKind.pickUp => CafeBody.ease((p - .12) / .12),
            CafeUseKind.putDown => 1 - CafeBody.ease((p - .78) / .12),
            _ => 1.0,
          };
          final left = onLeft(object.pivot);
          return hands(
            left,
            CafeHandContact(
              pose.pivot,
              pose.rotate(actor.right * (left ? 1 : -1)),
              pose.rotate(forward),
              reach,
              grip,
              CafeDeskGrip.pinch,
            ),
          );
        }
      case CafeUseKind.touch:
      case CafeUseKind.open:
      case CafeUseKind.close:
      case CafeUseKind.write:
        return hands(
          onLeft(object.pivot),
          CafeHandContact(
            object.pivot + const CafePoint(0, .036, 0),
            up * -1,
            forward,
            envelope(.32, .68),
            0,
            CafeDeskGrip.rest,
          ),
        );
      default:
        break;
    }
    return const CafeDeskContact();
  }
}
