part of 'cafe_world.dart';

enum CafeObjectKind { group, floor, prop, frame, light, garden, architecture }

class CafeObject {
  CafeObject(
    this.id,
    this.label,
    this.kind,
    this.pivot, {
    this.parent,
    this.support,
    this.footprint,
    this.type = CafeItemType.decoration,
    this.yaw = 0,
    this.seat,
    this.defaultState = true,
    this.defaultFinish = 0,
  });
  bool get isWindowDeskProp =>
      parent == 'desk.window.table' ||
      parent == CafeWorld.penTrayId ||
      id == CafeWorld.lineBookmarkId;

  final String id, label;
  final CafeObjectKind kind;
  final CafeItemType type;
  double get interactionReach {
    if (id == 'sound.musicbox') return 2.5;
    if (id.startsWith('ritual.')) return 2;
    if (id == CafeWorld.stonePagodaId ||
        id == CafeWorld.dailyBookId ||
        cafeRecommendedBookForObject(id) != null) {
      return 3.5;
    }
    return switch (type) {
      CafeItemType.chair => double.infinity,
      CafeItemType.lamp || CafeItemType.frame || CafeItemType.stoneStack => 3.5,
      CafeItemType.cup ||
      CafeItemType.volume ||
      CafeItemType.pencil ||
      CafeItemType.notebook ||
      CafeItemType.plant ||
      CafeItemType.vase ||
      CafeItemType.stack ||
      CafeItemType.cloth ||
      CafeItemType.fixture => 2,
      _ => 0,
    };
  }

  bool canUseFrom(CafePoint eye, {String? heldId}) =>
      interactionReach > 0 &&
      (heldId == id || (pivot - eye).length <= interactionReach);

  String useLabel(CafeSpace space) => switch (id) {
    CafeDeskTea.potId =>
      space.deskTea.leaves == null
          ? '다관 · 찻잎 고르기'
          : '다관 · ${space.deskTea.leaves!.label}',
    CafeDeskTea.kettleId => '물주전자 · 다관에 물 붓기',
    CafeWorld.stoneLanternId => '$label ${space.state(id) ? '끄기' : '켜기'}',
    CafeWorld.stoneStackId
        when space.stackedStones == CafeSpace.stoneStackLimit =>
      '완성한 돌탑',
    _ => label,
  };

  CafePoint get wateringPoint =>
      pivot +
      CafePoint(
        0,
        kind == CafeObjectKind.garden
            ? .07
            : id == CafeWorld.windowFloorPlant
            ? .23
            : .32,
        0,
      );

  final CafeSeat? seat;
  double yaw;
  final bool defaultState;
  final int defaultFinish;
  CafePoint pivot;
  String? parent;
  final Rect? support;
  Rect? footprint;
  int? defaultArtwork;
  Rect? frameBounds;
  List<Rect> ownedObstacles = [];
  List<List<CafePoint>> collisionPolygons = [];
}

extension CafePersonalObjects on CafeWorld {
  CafePoint _transform(CafePoint p, CafePoint pivot, CafePose pose) {
    final d = p - pivot, c = math.cos(pose.turn), s = math.sin(pose.turn);
    return CafePoint(
      pivot.x + d.x * c - d.z * s + pose.x,
      p.y + pose.y,
      pivot.z + d.x * s + d.z * c + pose.z,
    );
  }

  void _object(
    String id,
    String label,
    CafeObjectKind kind,
    CafePoint pivot,
    void Function() build, {
    Rect? support,
    Rect? footprint,
    CafeItemType? type,
    double yaw = 0,
    CafeSeat? seat,
    bool defaultState = true,
    int defaultFinish = 0,
  }) {
    final faceStart = faces.length,
        obstacleStart = obstacles.length,
        lampStart = pendantLights.length;
    final before = objects.keys.toSet(), parent = _buildingObject;
    _buildingObject = id;
    build();
    _buildingObject = parent;
    final pose = _itemPose(id);
    final base = CafeLayout.offset(id);
    CafePoint at(CafePoint p) => _transform(p + base, pivot + base, pose);
    CafePoint normal(CafePoint n) => CafePoint(
      n.x * math.cos(pose.turn) - n.z * math.sin(pose.turn),
      n.y,
      n.x * math.sin(pose.turn) + n.z * math.cos(pose.turn),
    );
    for (var i = faceStart; i < faces.length; i++) {
      final f = faces[i];
      faces[i] = CafeFace(
        f.points.map(at).toList(),
        f.color,
        wood: f.wood,
        unlit: f.unlit,
        garden: f.garden,
        sign: f.sign,
        doubleSided: f.doubleSided,
        layer: f.layer,
        textureCoordinates:
            f.textureCoordinates ??
            (!f.sign && !f.garden ? f.points.map(f.materialUv).toList() : null),
        target: f.target,
        signRow: f.signRow,
        surface: f.surface,
        grain: f.grain,
        vertexNormals: f.vertexNormals?.map(normal).toList(),
        vertexColors: f.vertexColors,
        litVertexColors: f.litVertexColors,
        materialTint: f.materialTint,
        objectId: f.objectId ?? id,
        part: f.part,
        modelMaterial: f.modelMaterial,
        artIndex: f.artIndex,
      );
    }
    Rect transformRect(Rect rect) {
      final points = [
        rect.topLeft,
        rect.topRight,
        rect.bottomLeft,
        rect.bottomRight,
      ].map((p) => at(CafePoint(p.dx, 0, p.dy))).toList();
      return Rect.fromLTRB(
        points.map((p) => p.x).reduce(math.min),
        points.map((p) => p.z).reduce(math.min),
        points.map((p) => p.x).reduce(math.max),
        points.map((p) => p.z).reduce(math.max),
      );
    }

    List<CafePoint> corners(Rect r) => [
      r.topLeft,
      r.topRight,
      r.bottomRight,
      r.bottomLeft,
    ].map((p) => at(CafePoint(p.dx, 0, p.dy))).toList();
    final polygons = [
      if (footprint != null) corners(footprint),
      for (final r in obstacles.skip(obstacleStart)) corners(r),
    ];
    Rect? bounds = footprint == null ? null : transformRect(footprint);
    final transformed = <Rect, Rect>{};
    for (var i = obstacleStart; i < obstacles.length; i++) {
      final rect = obstacles[i];
      final points = [
        rect.topLeft,
        rect.topRight,
        rect.bottomLeft,
        rect.bottomRight,
      ].map((p) => at(CafePoint(p.dx, 0, p.dy))).toList();
      final next = Rect.fromLTRB(
        points.map((p) => p.x).reduce(math.min),
        points.map((p) => p.z).reduce(math.min),
        points.map((p) => p.x).reduce(math.max),
        points.map((p) => p.z).reduce(math.max),
      );
      transformed[rect] = next;
      obstacles[i] = next;
      bounds = bounds?.expandToInclude(next) ?? next;
    }
    for (var i = lampStart; i < pendantLights.length; i++) {
      pendantLights[i] = at(pendantLights[i]);
    }
    for (final child in objects.values.where((o) => !before.contains(o.id))) {
      child.pivot = at(child.pivot);
      child.yaw += pose.turn;
      child.collisionPolygons = child.collisionPolygons
          .map((p) => p.map(at).toList())
          .toList();
      if (child.footprint != null) {
        child.footprint = transformRect(child.footprint!);
      }
      child.ownedObstacles = child.ownedObstacles
          .map((r) => transformed[r] ?? r)
          .toList();
    }
    if (support != null) {
      final safe = support.inflate(.001);
      final bool restsOnTop;
      if (parent == 'desk.window.table' && footprint != null) {
        final top = RRect.fromRectAndRadius(
          safe,
          Radius.circular(
            (writingDesk ? .06 : CafeLayout.writingTableRadius) - .015,
          ),
        );
        restsOnTop = corners(
          footprint,
        ).every((point) => top.contains(Offset(point.x, point.z)));
      } else {
        restsOnTop =
            bounds != null &&
            safe.contains(bounds.topLeft) &&
            safe.contains(bounds.bottomRight);
      }
      if (!restsOnTop) {
        layoutError = 'support';
      }
    }
    objects[id] = CafeObject(
      id,
      label,
      kind,
      at(pivot),
      parent: parent,
      support: support,
      footprint: bounds,
      type: type ?? _itemType(id, kind),
      yaw: yaw + pose.turn,
      seat: seat,
      defaultState: defaultState,
      defaultFinish: defaultFinish,
    );
    objects[id]!.ownedObstacles = obstacles.skip(obstacleStart).toList();
    objects[id]!.collisionPolygons = polygons;
  }

  String? _group(CafeTarget target) => switch (target) {
    CafeTarget.window => 'desk.window',
    CafeTarget.windowMiddle => 'desk.windowMiddle',
    CafeTarget.windowRear => 'desk.windowRear',
    CafeTarget.quiet => 'quiet',
    _ => null,
  };
  CafePoint _targetPoint(CafePoint p, CafeTarget t) {
    final id = _group(t);
    if (id == null) return p;
    final pivot = switch (id) {
      'quiet' => const CafePoint(-1.70, 0, -4.02),
      _ => CafePoint(-3.4, 0, CafeWorld.desk(t.seat!).z),
    };
    final base = CafeLayout.offset(id);
    return _transform(p + base, pivot + base, space.pose(id));
  }

  String? _tableId(CafeTarget t) =>
      (t == CafeTarget.gardenDesk || t == CafeTarget.tea)
      ? 'garden.table'
      : _group(t) == null
      ? null
      : '${_group(t)}.table';
  CafePoint _tablePoint(CafePoint p, CafeTarget t) {
    final id = _tableId(t);
    if (id == null) return _targetPoint(p, t);
    final bounds = CafeWorld.tableBounds(
      t.seat ?? CafeSeat.garden,
      compact: compactWritingDesk,
    );
    return _targetPoint(
      _transform(
        p,
        CafePoint(bounds.center.dx, 0, bounds.center.dy),
        space.pose(id),
      ),
      t,
    );
  }

  CafePoint targetAnchor(CafeTarget t) {
    if (t == CafeTarget.shared && objects[CafeWorld.readingChairId] != null) {
      return objects[CafeWorld.readingChairId]!.pivot +
          const CafePoint(0, .64, 0);
    }
    if (t == CafeTarget.stationery && objects[CafeWorld.penTrayId] != null) {
      return objects[CafeWorld.penTrayId]!.pivot + const CafePoint(0, .041, 0);
    }
    return _tablePoint(CafeWorld.anchor(t), t);
  }

  CafePoint targetApproach(CafeTarget t) {
    if (t == CafeTarget.stationery) return targetApproach(CafeTarget.window);
    if (t == CafeTarget.shared &&
        objects.containsKey(CafeWorld.readingChairId)) {
      final entry = chairAccess(CafeWorld.readingChairId).firstOrNull?.first;
      if (entry != null) return entry;
    }
    final p = _tablePoint(CafeWorld.approach(t), t);
    if (canStand(p)) return p;
    // Use a nearby clear point after an individual chair is moved.
    for (final radius in [.25, .45, .65]) {
      for (var i = 0; i < 16; i++) {
        final candidate =
            p +
            CafePoint(
              math.cos(i * math.pi / 8) * radius,
              0,
              math.sin(i * math.pi / 8) * radius,
            );
        if (canStand(candidate)) return candidate;
      }
    }
    return p;
  }

  CafePoint targetDesk(CafeSeat s) {
    if (s == CafeSeat.garden) {
      return objects['garden.book']?.pivot ?? CafeWorld.desk(s);
    }
    final id = _group(CafeTarget.forSeat(s));
    return objects['$id.book']?.pivot ??
        _tablePoint(CafeWorld.desk(s), CafeTarget.forSeat(s));
  }

  CafeCamera seatedCamera(CafeSeat s, {String? chairId}) {
    final chair = objects[chairId] ?? objects[defaultChairId(s)];
    if (chair?.type == CafeItemType.chair) {
      return CafeCamera(
        position: chair!.pivot + const CafePoint(0, 1.18, 0),
        yaw:
            chair.yaw + (s == CafeSeat.window && space.home.mood > 0 ? .18 : 0),
        pitch: switch (s) {
          CafeSeat.shared => -.19,
          CafeSeat.window when space.home.mood > 0 => -.32,
          _ => -.50,
        },
      );
    }
    final base = CafeCamera.seated(s), t = CafeTarget.forSeat(s);
    final id = _group(t);
    return CafeCamera(
      position: _targetPoint(base.position, t),
      yaw: base.yaw + space.pose(id ?? '').turn,
      pitch: base.pitch,
    );
  }

  String? defaultChairId(CafeSeat seat) {
    final id = _group(CafeTarget.forSeat(seat));
    if (seat == CafeSeat.shared) return CafeWorld.readingChairId;
    final candidate = '$id.chair';
    return objects[candidate]?.type == CafeItemType.chair ? candidate : null;
  }

  /// Deliberate side steps reserve a narrower lane than normal walking.
  /// The selected chair is tested in its own axes: its curved rail has
  /// no material in front of the seat or past its widest side.
  Iterable<List<CafePoint>> chairAccess(String id) sync* {
    final chair = objects[id]!;
    final right = CafePoint(math.cos(chair.yaw), 0, math.sin(chair.yaw));
    final forward = CafePoint(math.sin(chair.yaw), 0, -math.cos(chair.yaw));
    final pivot = chair.pivot + const CafePoint(0, 1.62, 0);
    final furniture = objects.values.where(
      (item) => item.kind == CafeObjectKind.floor,
    );
    final owned = furniture.expand((item) => item.ownedObstacles).toSet();
    final walls = obstacles
        .where((r) => !owned.contains(r))
        .map((r) => r.inflate(.105))
        .toList();
    final nearby = furniture
        .where((item) => item.id != id && (item.pivot - chair.pivot).length < 3)
        .expand((item) => item.collisionPolygons)
        .toList();

    bool blocks(CafePoint point, List<CafePoint> polygon) {
      for (var i = 0; i < polygon.length; i++) {
        final a = polygon[i], b = polygon[(i + 1) % polygon.length];
        final edge = b - a, offset = point - a;
        if (edge.x * offset.z - edge.z * offset.x < -.105 * edge.length) {
          return false;
        }
      }
      return true;
    }

    bool clear(CafePoint a, CafePoint b) {
      final steps = ((a - b).length / .045).ceil().clamp(1, 100);
      for (var i = 0; i <= steps; i++) {
        final p = CafePoint.lerp(a, b, i / steps);
        final point = Offset(p.x, p.z);
        if (!walkBounds.deflate(.105).contains(point) ||
            walls.any((r) => r.contains(point)) ||
            nearby.any((polygon) => blocks(p, polygon))) {
          return false;
        }
      }
      return true;
    }

    // The upholstered chair has arms. Its only entry is from the open front.
    if (CafeWorld.isLoungeChair(id)) {
      final front = pivot + forward * .42;
      for (final distance in [1.00, 1.14]) {
        for (final offset in [0.0, .16, -.16]) {
          final entry = pivot + forward * distance + right * offset;
          if (canStand(entry) && clear(entry, front)) yield [entry, front];
        }
      }
      return;
    }

    for (final width in [.40, .49, .63]) {
      for (final side in [right * width, right * -width]) {
        final entry = pivot + side - forward * .55;
        if (!canStand(entry)) continue;
        for (final distance in [.26, .24, .29, .21]) {
          final front = pivot + forward * distance;
          final corner = front + side;
          if (clear(entry, corner) && clear(corner, front)) {
            yield [entry, corner, front];
            break;
          }
        }
      }
    }
  }

  CafePoint chairApproach(String id) =>
      chairAccess(id).firstOrNull?.first ??
      targetApproach(CafeTarget.forSeat(objects[id]!.seat!));

  bool _itemChanged(String id) {
    String? next = id;
    while (next != null) {
      final p = space.pose(next);
      if (p.x != 0 || p.z != 0 || p.turn != 0) return true;
      next = objects[next]?.parent;
    }
    return false;
  }

  bool _itemsOverlap(CafeObject a, CafeObject b, {double gap = 0}) {
    bool overlap(List<CafePoint> p, List<CafePoint> q) {
      for (final points in [p, q]) {
        for (var i = 0; i < points.length; i++) {
          final edge = points[(i + 1) % points.length] - points[i];
          final axis = CafePoint(-edge.z, 0, edge.x).normalized;
          final pp = p.map((v) => v.dot(axis)), qq = q.map((v) => v.dot(axis));
          if (pp.reduce(math.max) + gap <= qq.reduce(math.min) ||
              qq.reduce(math.max) + gap <= pp.reduce(math.min)) {
            return false;
          }
        }
      }
      return true;
    }

    return a.collisionPolygons.any(
      (p) => b.collisionPolygons.any((q) => overlap(p, q)),
    );
  }

  String? validateLayout() {
    if (layoutError != null) return layoutError;
    for (final obj in objects.values) {
      final pose = space.pose(obj.id);
      if (obj.kind != CafeObjectKind.frame && pose.y.abs() > .0001) {
        return 'support';
      }
      if (obj.kind == CafeObjectKind.frame &&
          (pose.z.abs() > .0001 ||
              pose.turn.abs() > .0001 ||
              obj.pivot.x.abs() > 3.8 ||
              obj.pivot.y < 1.2 ||
              obj.pivot.y > 2.2)) {
        return 'wall';
      }
      if (obj.kind == CafeObjectKind.light &&
          (pose.x != 0 || pose.z != 0 || pose.turn != 0)) {
        return 'fixed';
      }
      if (obj.frameBounds != null) {
        for (final other in objects.values.where(
          (v) =>
              v.id != obj.id &&
              v.frameBounds != null &&
              (v.pivot.z - obj.pivot.z).abs() < .12,
        )) {
          if (obj.frameBounds!.inflate(.02).overlaps(other.frameBounds!)) {
            return 'overlap';
          }
        }
      }
    }
    for (final obj in objects.values.where(
      (o) => o.kind == CafeObjectKind.prop && _itemChanged(o.id),
    )) {
      if (obj.type == CafeItemType.cloth || obj.footprint == null) continue;
      for (final other in objects.values.where(
        (o) =>
            o.id != obj.id &&
            o.parent == obj.parent &&
            o.kind == CafeObjectKind.prop &&
            o.type != CafeItemType.cloth &&
            o.footprint != null &&
            (o.pivot.y - obj.pivot.y).abs() < .08,
      )) {
        if (_stackedDeskBooks &&
            ((obj.id == CafeWorld.sourceBookId &&
                    other.id == CafeWorld.dailyBookId) ||
                (obj.id == CafeWorld.dailyBookId &&
                    other.id == CafeWorld.sourceBookId))) {
          continue;
        }
        if (_itemsOverlap(obj, other, gap: -.005)) {
          return 'overlap';
        }
      }
    }
    for (final obj in objects.values.where(
      (o) => o.kind == CafeObjectKind.floor,
    )) {
      final b = obj.footprint;
      if (b == null || !_itemChanged(obj.id)) continue;
      if (b.left < walkBounds.left ||
          b.right > walkBounds.right ||
          b.top < walkBounds.top ||
          b.bottom > walkBounds.bottom) {
        return 'boundary';
      }
      if (b.overlaps(const Rect.fromLTRB(-4.35, -2.1, -3.94, 2.1)) ||
          (!courtyard &&
              b.overlaps(
                const Rect.fromLTRB(
                  -3.94,
                  CafeLayout.gardenAisle - CafeLayout.gardenAisleHalfWidth,
                  .65,
                  CafeLayout.gardenAisle + CafeLayout.gardenAisleHalfWidth,
                ),
              ))) {
        return 'door';
      }
      final owned = objects.values
          .where((o) => o.kind == CafeObjectKind.floor)
          .expand((o) => o.ownedObstacles)
          .toSet();
      for (final obstacle in obstacles.where((r) => !owned.contains(r))) {
        if (b.inflate(.02).overlaps(obstacle)) return 'overlap';
      }
      for (final other in objects.values.where(
        (o) =>
            o.kind == CafeObjectKind.floor &&
            o.id != obj.id &&
            o.footprint != null,
      )) {
        if (_itemsOverlap(obj, other, gap: .025)) return 'overlap';
      }
    }
    for (final item in objects.values.where(
      (o) => o.kind == CafeObjectKind.garden && _itemChanged(o.id),
    )) {
      final p = item.pivot;
      if (p.x.abs() > 4.05 || p.z < -2.7 || p.z > 2.55) return 'boundary';
      if (item.type == CafeItemType.plant) {
        // Keep plants on the banks, away from pond, bench and returning door.
        if (math.pow((p.x - CafeLayout.pond.x) / 1.24, 2) +
                    math.pow((p.z - 1) / 1.56, 2) <
                1 ||
            (p.x > 2.5 && p.z > -.9) ||
            (p.x.abs() < 1.1 && p.z > .6)) {
          return 'support';
        }
      }
      if (item.type == CafeItemType.table &&
          (p.x < 2.85 || p.x > 3.18 || p.z < .3 || p.z > .9)) {
        return 'support';
      }
    }
    if (!canStand(CafeCamera.entrance.position) && !courtyard) {
      return 'entrance';
    }
    final start = courtyard
        ? CafeCamera.courtyardEntrance.position
        : CafeCamera.entrance.position;
    if (!courtyard &&
        objects.values.any(
          (item) =>
              item.seat != null &&
              _itemChanged(item.id) &&
              !chairAccess(
                item.id,
              ).any((lane) => path(start, lane.first).isNotEmpty),
        )) {
      return 'path';
    }
    for (final t in targets) {
      if (path(start, targetApproach(t)).isEmpty) return 'path';
    }
    return null;
  }

  CafePose _itemPose(String id) {
    if (id == CafeWorld.lineBookmarkId) return const CafePose();
    if (!writingDesk || space.poses.containsKey(id)) return space.pose(id);
    if (compactWritingDesk) {
      return switch (id) {
        'desk.window.book' => const CafePose(x: -.02),
        'desk.window.vase' => const CafePose(x: -.15, z: -.405),
        'lamp.desk.window' => const CafePose(x: -.165, z: -.095),
        CafeDeskTea.cupId => const CafePose(x: .080, z: .710),
        CafeDeskTea.kettleId => const CafePose(x: .425, z: .215),
        CafeDeskTea.potId => const CafePose(
          x: .280,
          z: -.050,
          turn: math.pi / 2 + .15,
        ),
        CafeWorld.penTrayId => const CafePose(),
        _ => space.pose(id),
      };
    }
    return switch (id) {
      CafeDeskTea.cupId => const CafePose(x: -.404, z: .805),
      CafeDeskTea.kettleId => const CafePose(x: -.016, z: .157),
      CafeDeskTea.potId => const CafePose(x: -.163, z: -.113),
      CafeWorld.penTrayId => const CafePose(),
      _ => space.pose(id),
    };
  }

  CafePose placementPose(String id) =>
      _deskBookPlacementPoses[id] ?? _itemPose(id);

  CafeSpace placed(String id, CafePoint point) {
    final object = objects[id]!, current = placementPose(id);
    var delta = point - object.pivot;
    final parent = object.parent;
    if (parent != null) {
      var angle = 0.0;
      String? ancestor = parent;
      while (ancestor != null) {
        angle -= space.pose(ancestor).turn;
        ancestor = objects[ancestor]?.parent;
      }
      delta = CafePoint(
        delta.x * math.cos(angle) - delta.z * math.sin(angle),
        delta.y,
        delta.x * math.sin(angle) + delta.z * math.cos(angle),
      );
    }
    final wall = object.kind == CafeObjectKind.frame;
    return space.copy(
      poses: {
        ...space.poses,
        id: current.copy(
          x: current.x + delta.x,
          y: wall ? current.y + delta.y : current.y,
          z: wall ? current.z : current.z + delta.z,
        ),
      },
    );
  }
}
