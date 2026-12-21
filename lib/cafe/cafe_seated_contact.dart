part of 'cafe_world.dart';

/// The same world-space motion drives each prop and the grip that follows it.
/// A null hand leaves that hand relaxed on the desk.
class CafeDeskContact {
  const CafeDeskContact({this.right, this.left, this.reach = 0, this.grip = 0});
  final CafePoint? right, left;
  final double reach, grip;
}

extension CafeDeskContacts on CafeWorld {
  CafeDeskContact deskContact(CafeCamera actor, CafeUseFrame? use) {
    if (use == null) return const CafeDeskContact();
    final object = objects[use.id];
    if (object == null) return const CafeDeskContact();
    final p = use.progress;
    double between(double start, double end) =>
        CafeBody.ease(p / start) * (1 - CafeBody.ease((p - end) / (1 - end)));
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
        final primary =
            pose.base +
            pose.rotate(
              water
                  ? const CafePoint(0, .205, 0)
                  : const CafePoint(-.080, .064, 0),
            );
        return CafeDeskContact(
          right: primary,
          left: water || cup
              ? null
              : pose.base + pose.rotate(const CafePoint(0, .116, 0)),
          reach: between(.12, .90),
          grip: between(.16, .90),
        );
      case CafeUseKind.sipDeskTea:
        final lift = cafePropLift(use);
        final held = cafeHeldPoint(actor, object.type, use, thirdPerson: true);
        final rotation =
            (actor.yaw - object.yaw + math.pi) % (2 * math.pi) - math.pi;
        final target =
            CafePoint.lerp(object.pivot, held, lift) +
            _useRotate(
              const CafePoint(-.045, .060, 0),
              rotation * lift,
              _propPitch(actor, use, false, false, _sipTilt(use), true) * lift,
            );
        return CafeDeskContact(
          right: target,
          reach: between(.20, .92),
          grip: between(.22, .91),
        );
      case CafeUseKind.addTeaLeaves:
        final dish = objects[CafeDeskTea.leafDishId];
        if (dish == null) return const CafeDeskContact();
        final toward = CafePoint(
          object.pivot.x - dish.pivot.x,
          0,
          object.pivot.z - dish.pivot.z,
        ).normalized;
        final approach =
            CafeBody.ease((p - .12) / .27) *
            (1 - CafeBody.ease((p - .78) / .22));
        final held = object.pivot - toward * .047 + const CafePoint(0, .151, 0);
        final pivot =
            CafePoint.lerp(dish.pivot, held, approach) +
            CafePoint(0, .045 * math.sin(approach * math.pi), 0);
        final lid =
            object.pivot +
            const CafePoint(0, .116, 0) +
            _useRotate(_CafeTeaGeometry._teaLidRest, object.yaw, 0) *
                CafeBody.ease(p / .28);
        return CafeDeskContact(
          right: pivot - toward * .036 + const CafePoint(0, .020, 0),
          left: lid,
          reach: between(.18, .90),
          grip: between(.22, .90),
        );
      case CafeUseKind.pickUp:
      case CafeUseKind.putDown:
      case CafeUseKind.hold:
        if (object.parent == CafeWorld.penTrayId &&
            object.type == CafeItemType.pencil) {
          final pose = _deskPenMovement(actor, use, object, thirdPerson: true);
          final reach = switch (use.kind) {
            CafeUseKind.pickUp => CafeBody.ease(p / .22),
            CafeUseKind.putDown => 1 - CafeBody.ease((p - .83) / .17),
            _ => 1.0,
          };
          return CafeDeskContact(
            right: pose.pivot + pose.rotate(const CafePoint(0, .045, 0)),
            reach: reach,
            grip: reach,
          );
        }
      case CafeUseKind.touch:
      case CafeUseKind.open:
      case CafeUseKind.close:
      case CafeUseKind.write:
        return CafeDeskContact(
          right: object.pivot + const CafePoint(0, .036, 0),
          reach: between(.32, .68),
        );
      default:
        break;
    }
    return const CafeDeskContact();
  }
}
