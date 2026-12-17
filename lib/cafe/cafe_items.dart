part of 'cafe_world.dart';

enum CafeItemType {
  group,
  table,
  chair,
  cup,
  notebook,
  pencil,
  vase,
  plant,
  volume,
  lamp,
  frame,
  cloth,
  stack,
  fixture,
  stoneStack,
  decoration;

  String get category => switch (this) {
    group || table || chair => '가구',
    lamp => '조명',
    volume => '책',
    plant => '식물',
    frame => '그림',
    _ => '소품',
  };
}

CafeItemType _itemType(String id, CafeObjectKind kind) {
  if (kind == CafeObjectKind.group) return CafeItemType.group;
  if (kind == CafeObjectKind.frame) return CafeItemType.frame;
  if (id.startsWith('plant.') ||
      id.startsWith('garden.tree') ||
      id.startsWith('garden.flowers')) {
    return CafeItemType.plant;
  }
  if (id.startsWith('lamp.')) return CafeItemType.lamp;
  if (id.contains('.chair')) return CafeItemType.chair;
  if (id.endsWith('.table')) return CafeItemType.table;
  if (id.contains('.cup')) return CafeItemType.cup;
  if (id.contains('.book')) return CafeItemType.notebook;
  if (id.contains('.pen')) return CafeItemType.pencil;
  if (id.contains('.vase')) return CafeItemType.vase;
  return CafeItemType.decoration;
}

extension _IndividualCafeItems on CafeWorld {
  void _noteItem(
    String id,
    String label,
    double x,
    double y,
    double z, {
    double angle = 0,
    required Rect support,
    bool bookmark = false,
    bool blank = false,
  }) {
    final w = math.cos(angle).abs() * .43 + math.sin(angle).abs() * .30;
    final d = math.sin(angle).abs() * .43 + math.cos(angle).abs() * .30;
    _object(
      id,
      label,
      CafeObjectKind.prop,
      CafePoint(x, y, z),
      () {
        final start = faces.length;
        _book(0, 0, 0, blank: blank, bookmark: bookmark);
        final source = faces.sublist(start);
        faces.removeRange(start, faces.length);
        final open = space.state(
          id,
          fallback: id == 'shared.book' ? space.bookOpen : true,
        );
        for (final f in CafeUseGeometry._foldBook(source, open ? 1 : 0)) {
          faces.add(
            _useFace(
              f,
              (q) => CafePoint(x, y, z) + _useRotate(q, angle, 0),
              (n) => _useRotate(n, angle, 0),
            ),
          );
        }
      },
      support: support,
      yaw: angle,
      footprint: Rect.fromCenter(center: Offset(x, z), width: w, height: d),
    );
  }

  void _cupItem(
    String id,
    String label,
    double x,
    double y,
    double z, {
    required Rect support,
    double radius = .052,
    bool filled = true,
  }) {
    _object(
      id,
      label,
      CafeObjectKind.prop,
      CafePoint(x, y, z),
      () => _cup(x, y, z, radius: radius, filled: filled),
      support: support,
      defaultState: filled,
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: radius * 3.1,
        height: radius * 2.85,
      ),
    );
  }

  void _deskBooks(double z, Rect support) {
    if (writingDesk) {
      final daily = deskDailyBookIndex;
      final books =
          [
            (CafeWorld.sourceBookId, recentBookIndex, .273),
            if (daily != null) (CafeWorld.dailyBookId, daily, -.273),
          ]..sort(
            (a, b) => (space.poses.containsKey(b.$1) ? 1 : 0).compareTo(
              space.poses.containsKey(a.$1) ? 1 : 0,
            ),
          );
      for (final (id, index, side) in books) {
        final preferred = Offset(-3.966, z + side);
        const width = .197, length = .215;
        final explicit = space.poses.containsKey(id);
        final position = explicit
            ? null
            : [
                    preferred,
                    preferred.translate(-.13, 0),
                    preferred.translate(0, side.sign * .19),
                    preferred.translate(-.13, side.sign * .19),
                  ]
                  .where(
                    (point) => _deskBookFits(id, point, width, length, support),
                  )
                  .firstOrNull;
        _deskVolume(
          id,
          index,
          z,
          support,
          position: position,
          width: position == null ? .116 : width,
          length: position == null ? .155 : length,
        );
      }
      return;
    }
    const lowerWidth = .196, lowerLength = .300;
    const upperWidth = .160, upperLength = .240;
    final lower = Offset(-4.070, z);
    final upper = Offset(-4.116, z - .010);
    final daily = deskDailyBookIndex;
    final stack =
        daily != null &&
        !space.poses.containsKey(CafeWorld.sourceBookId) &&
        !space.poses.containsKey(CafeWorld.dailyBookId) &&
        _deskBookFits(
          CafeWorld.sourceBookId,
          lower,
          lowerWidth,
          lowerLength,
          support,
        ) &&
        _deskBookFits(
          CafeWorld.dailyBookId,
          upper,
          upperWidth,
          upperLength,
          support,
        );
    _stackedDeskBooks = stack;
    void sourceBook() {
      _deskVolume(
        CafeWorld.sourceBookId,
        recentBookIndex,
        z,
        support,
        position: stack ? lower : null,
        width: stack
            ? lowerWidth
            : recentBookIndex == null
            ? .112
            : .116,
        length: stack
            ? lowerLength
            : recentBookIndex == null
            ? .151
            : .155,
        showSpineTitle: stack,
      );
    }

    void dailyBook(int index) {
      _deskVolume(
        CafeWorld.dailyBookId,
        index,
        z,
        support,
        position: stack ? upper : null,
        width: stack ? upperWidth : .116,
        length: stack ? upperLength : .155,
        elevated: stack,
      );
    }

    if (daily != null && space.poses.containsKey(CafeWorld.dailyBookId)) {
      dailyBook(daily);
      sourceBook();
    } else {
      sourceBook();
      if (daily != null) dailyBook(daily);
    }
  }

  bool _deskBookFits(
    String id,
    Offset center,
    double width,
    double length,
    Rect support,
  ) {
    final angle = space.pose(id).turn;
    final c = math.cos(angle).abs(), s = math.sin(angle).abs();
    final bounds = Rect.fromCenter(
      center: center,
      width: c * width + s * length,
      height: c * length + s * width,
    );
    final roundedTop = RRect.fromRectAndRadius(
      support,
      const Radius.circular(CafeLayout.writingTableRadius - .015),
    );
    return roundedTop.contains(bounds.topLeft) &&
        roundedTop.contains(bounds.topRight) &&
        roundedTop.contains(bounds.bottomLeft) &&
        roundedTop.contains(bounds.bottomRight) &&
        objects.values.every(
          (object) =>
              object.parent != _buildingObject ||
              object.footprint?.overlaps(bounds) != true,
        );
  }

  void _deskVolume(
    String id,
    int? index,
    double z,
    Rect support, {
    Offset? position,
    required double width,
    required double length,
    bool elevated = false,
    bool showSpineTitle = false,
  }) {
    final source = id == CafeWorld.sourceBookId;
    final pose = space.pose(id);
    final offset = Offset(pose.x, pose.z);
    final rest = Offset(
      index == null ? -3.481 : -3.490,
      z + (source ? .114 : -.084),
    );
    var base = rest;
    if (position != null) {
      base = position - offset;
    } else if (space.poses.isNotEmpty && !space.poses.containsKey(id)) {
      for (final dz in [0.0, -.18, .18]) {
        final candidate = base.translate(0, dz);
        if (_deskBookFits(id, candidate + offset, width, length, support)) {
          base = candidate;
          break;
        }
      }
    }
    _deskBookPlacementPoses[id] = pose.copy(
      x: pose.x + base.dx - rest.dx,
      z: pose.z + base.dy - rest.dy,
    );
    final x = base.dx, side = base.dy;
    const restingSurface = .7525, lowerHeight = .044;
    final bottom = restingSurface + (elevated ? lowerHeight : 0);
    final height = elevated ? .035 : lowerHeight;
    final top = bottom + height;
    final title = CafeSignAtlas.bookLabel(
      index ?? cafeRecommendedBooks.length,
    ).deflate(2);
    const defaultFinish = 0;
    final color = (source
        ? const [Color(0xff53604e), Color(0xff815b4d), Color(0xff586674)]
        : const [
            Color(0xffd7c6a6),
            Color(0xff734e45),
            Color(0xff4e5c6c),
          ])[space.finish(id, fallback: defaultFinish)];
    final label = index == null
        ? '원문 찾기'
        : '${source ? '읽던 책' : '오늘의 한 권'} · ${cafeRecommendedBooks[index].title}';
    _object(
      id,
      label,
      CafeObjectKind.prop,
      CafePoint(x, bottom + .010, side),
      () {
        final start = faces.length;
        const board = .007;
        for (final (edge, cover) in [
          (bottom + board, true),
          (top - board, false),
          (top, true),
        ]) {
          _roundedSlab(
            x,
            side,
            cover ? width : width - .011,
            cover ? length : length - .012,
            top: edge,
            thickness: cover ? board : height - 2 * board,
            radius: cover ? .009 : .006,
            cornerSteps: reducedDetail ? 2 : 4,
            topCellSize: .15,
            color: cover ? color : const Color(0xffe9d8b6),
            surface: cover ? CafeSurface.cord : CafeSurface.paper,
          );
        }
        for (final sideSign in [-1, 1]) {
          final paperEdge = side + sideSign * (length - .012) / 2;
          for (final fraction in [.24, .45, .66, .81]) {
            final y = bottom + board + fraction * (height - 2 * board);
            quad(
              CafePoint(x - width / 2 + .014, y, paperEdge),
              CafePoint(x + width / 2 - .014, y, paperEdge),
              CafePoint(x + width / 2 - .014, y + .0006, paperEdge),
              CafePoint(x - width / 2 + .014, y + .0006, paperEdge),
              const Color(0xffc7b79b),
              doubleSided: true,
            );
          }
        }
        final spineX = x + width / 2 - .003;
        box(
          spineX,
          (bottom + top) / 2,
          side,
          .007,
          height,
          length - .004,
          color,
          surface: CafeSurface.cord,
        );
        if (showSpineTitle) {
          for (final edge in [-1, 1]) {
            final band = side + edge * (length / 2 - .013);
            box(
              spineX + .0039,
              (bottom + top) / 2,
              band,
              .0009,
              height - .003,
              .003,
              CafeWorld.brass,
            );
          }
        }
        if (source && index != null) {
          box(
            x - .012,
            bottom + .0018,
            side + length / 2 + .003,
            .010,
            .003,
            .023,
            const Color(0xffa76b45),
          );
        }
        for (final face in faces.skip(start)) {
          if (face.surface == CafeSurface.cord) face.materialTint = color;
        }
        if (writingDesk) {
          final line = Color.lerp(color, CafeWorld.brass, .68)!;
          final u = width / 2 - .011, v = length / 2 - .011;
          final coverY = top + .0004;
          void inlay(double x1, double z1, double x2, double z2) => quad(
            CafePoint(x + x1, coverY, side + z1),
            CafePoint(x + x1, coverY, side + z2),
            CafePoint(x + x2, coverY, side + z2),
            CafePoint(x + x2, coverY, side + z1),
            line,
            doubleSided: true,
          );
          const stroke = .0012;
          for (final edge in [-1, 1]) {
            inlay(edge * u - stroke, -v, edge * u + stroke, v);
            inlay(-u, edge * v - stroke, u, edge * v + stroke);
          }
        }
        if (!space.state(id)) return;
        final labelDepth = width * (writingDesk ? .24 : .33);
        final labelWidth = length * .39;
        _deskBookTitle(
          [
            CafePoint(x + labelDepth, top + .0006, side + labelWidth),
            CafePoint(x + labelDepth, top + .0006, side - labelWidth),
            CafePoint(x - labelDepth, top + .0006, side - labelWidth),
            CafePoint(x - labelDepth, top + .0006, side + labelWidth),
          ],
          title,
          part: 'desk-book.cover-title',
        );
        if (showSpineTitle) {
          final front = x + width / 2 + .001;
          _deskBookTitle(
            [
              CafePoint(front, bottom + .007, side + labelWidth),
              CafePoint(front, bottom + .007, side - labelWidth),
              CafePoint(front, top - .006, side - labelWidth),
              CafePoint(front, top - .006, side + labelWidth),
            ],
            title,
            part: 'desk-book.spine-title',
          );
        }
      },
      type: CafeItemType.volume,
      defaultFinish: defaultFinish,
      support: support,
      footprint: Rect.fromCenter(center: base, width: width, height: length),
    );
  }

  void _deskBookTitle(
    List<CafePoint> corners,
    Rect title, {
    required String part,
  }) {
    faces.add(
      CafeFace(
        corners,
        CafeWorld.cream,
        part: part,
        sign: true,
        textureCoordinates: [
          for (final point in [
            title.bottomLeft,
            title.bottomRight,
            title.topRight,
            title.topLeft,
          ])
            Offset(
              point.dx / CafeSignAtlas.width,
              point.dy / CafeSignAtlas.height,
            ),
        ],
      ),
    );
  }

  void _deskPenTray(double z, Rect support) {
    const x = -3.981, floor = .765;
    final center = CafePoint(x, floor, z);
    _object(
      CafeWorld.penTrayId,
      '필기구 고르기',
      CafeObjectKind.prop,
      center,
      () {
        const walnut = Color(0xff715342);
        _roundedSlab(
          x,
          z,
          .286,
          .204,
          top: floor,
          thickness: .014,
          radius: .016,
          color: walnut,
          surface: CafeSurface.walnut,
          cornerSteps: reducedDetail ? 3 : 5,
          topCellSize: .14,
        );
        for (final edge in [-1, 1]) {
          box(
            x,
            floor + .005,
            z + edge * .097,
            .262,
            .011,
            .009,
            walnut,
            surface: CafeSurface.walnut,
          );
          box(
            x + edge * .137,
            floor + .005,
            z,
            .009,
            .011,
            .183,
            walnut,
            surface: CafeSurface.walnut,
          );
        }
        for (final pen in CafeDeskPen.values) {
          final lane = z + (1 - pen.index) * .061;
          final selected = pen == space.deskPen;
          _object(
            CafeWorld.deskPenId(pen),
            selected ? '${pen.label} · 선택됨' : '${pen.label} 고르기',
            CafeObjectKind.prop,
            CafePoint(x, floor + .015, lane),
            () {
              _roundedSlab(
                x,
                lane,
                .259,
                .055,
                top: floor + .001,
                thickness: .001,
                radius: .007,
                cornerSteps: 2,
                topCellSize: .15,
                color: selected
                    ? const Color(0xff9d8564)
                    : const Color(0xff5d493c),
              );
              switch (pen) {
                case CafeDeskPen.fountain:
                  _fountainPen(x, floor + .017, lane, display: true);
                case CafeDeskPen.ballpoint:
                  _ballpointPen(x, floor + .009, lane, display: true);
                case CafeDeskPen.pencil:
                  _pencil(x, floor + .012, lane);
              }
            },
            type: CafeItemType.pencil,
          );
        }
      },
      support: support,
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: .286,
        height: .204,
      ),
      type: CafeItemType.fixture,
    );
  }

  void _deskPenHolder(double deskZ, Rect support) {
    const x = -4.130, y = .752, baseRadius = .043;
    final z = deskZ - .318;
    final center = CafePoint(x, y, z);
    final desk = _target;
    _target = CafeTarget.stationery;
    _object(
      CafeWorld.penTrayId,
      '필기구 고르기',
      CafeObjectKind.prop,
      center,
      () {
        const ceramic = Color(0xffdfcfb3);
        _turned(
          x,
          z,
          [
            (y, 0),
            (y, .035),
            (y + .006, .039),
            (y + .019, baseRadius),
            (y + .078, .036),
            (y + .082, .034),
            (y + .080, .030),
            (y + .072, .029),
            (y + .014, .034),
            (y + .014, 0),
          ],
          ceramic,
          sides: reducedDetail ? 12 : 20,
          part: 'penholder.glaze',
        );
        final spares = space.spareDeskPens;
        for (var index = 0; index < spares.length; index++) {
          final pen = spares[index], side = index == 0 ? 1.0 : -1.0;
          final foot = center + CafePoint(.005, .022, side * .011);
          final cap =
              center +
              CafePoint(
                index == 0 ? .025 : -.017,
                pen == CafeDeskPen.pencil ? .187 : .201,
                side * .027,
              );
          final kindColor = switch (pen) {
            CafeDeskPen.fountain => const Color(0xff43594c),
            CafeDeskPen.ballpoint => const Color(0xff445065),
            CafeDeskPen.pencil => const Color(0xffb8986d),
          };
          final radius = pen == CafeDeskPen.fountain ? .009 : .0068;
          final metal = pen == CafeDeskPen.fountain
              ? CafeWorld.brass
              : const Color(0xffa29a8b);
          _object(
            CafeWorld.sparePenId(index),
            '${pen.label} 꺼내기',
            CafeObjectKind.prop,
            CafePoint.lerp(foot, cap, .74),
            () {
              CafePoint p(double t) => CafePoint.lerp(foot, cap, t);
              final sides = reducedDetail ? 7 : 10;
              _rod(foot, cap, radius, kindColor, sides: sides);
              _rod(p(.73), p(.76), radius + .0008, metal, sides: sides);
              if (pen != CafeDeskPen.pencil) {
                final clip = CafePoint(radius, 0, 0);
                _rod(p(.77) + clip, p(.96) + clip, .0019, metal, sides: 5);
              } else {
                _rod(p(.98), p(1.03), radius * .76, metal, sides: sides);
              }
            },
            type: CafeItemType.pencil,
          );
        }
      },
      support: support,
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: .086,
        height: .086,
      ),
      type: CafeItemType.fixture,
    );
    _target = desk;
  }

  void _pencilItem(
    String id,
    String label,
    double x,
    double y,
    double z, {
    required Rect support,
    double angle = 0,
    bool fountain = false,
  }) {
    _object(
      id,
      label,
      CafeObjectKind.prop,
      CafePoint(x, y, z),
      () {
        final start = faces.length;
        if (fountain) {
          switch (space.deskPen) {
            case CafeDeskPen.fountain:
              _fountainPen(x, y, z);
            case CafeDeskPen.ballpoint:
              _ballpointPen(x, y - .005, z);
            case CafeDeskPen.pencil:
              _pencil(x, y - .006, z);
          }
        } else {
          _pencil(x, y, z);
        }
        _rotateItemFaces(start, CafePoint(x, y, z), angle);
      },
      support: support,
      yaw: angle,
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: math.cos(angle).abs() * .28 + math.sin(angle).abs() * .02,
        height: math.sin(angle).abs() * .28 + math.cos(angle).abs() * .02,
      ),
    );
  }

  void _ballpointPen(double x, double y, double z, {bool display = false}) {
    const metal = Color(0xffa8a3a0);
    final barrel = display
        ? const Color(0xff332d2f)
        : const [
            Color(0xff332d2f),
            Color(0xff785548),
            Color(0xff405875),
          ][deskInk];
    final sides = reducedDetail ? 8 : 12;
    final start = faces.length;
    CafePoint at(double dx) => CafePoint(x + dx, y, z);
    _rod(at(-.109), at(.086), .0062, barrel, sides: sides);
    _rod(at(-.122), at(-.105), .0035, metal, sides: sides);
    _rod(at(.069), at(.088), .0064, metal, sides: sides);
    box(x - .082, y + .006, z, .046, .0025, .004, metal);
    for (var i = 0; i < sides; i++) {
      final a = 2 * math.pi * i / sides;
      final b = 2 * math.pi * (i + 1) / sides;
      CafePoint ring(double dx, double r, double turn) =>
          at(dx) + CafePoint(0, r * math.cos(turn), r * math.sin(turn));
      quad(
        ring(.086, .0062, a),
        ring(.112, .0017, a),
        ring(.112, .0017, b),
        ring(.086, .0062, b),
        metal,
        doubleSided: true,
      );
    }
    _rod(at(.111), at(.118), .0015, CafeWorld.dark, sides: 5);
    for (final face in faces.skip(start)) {
      face.part = 'pen.ballpoint';
    }
  }

  void _fountainPen(double x, double y, double z, {bool display = false}) {
    final finish = space.finishes[_buildingObject];
    final barrel = display
        ? const Color(0xff30493b)
        : finish == null
        ? const [
            Color(0xff302923),
            Color(0xff71513b),
            Color(0xff344c66),
          ][deskInk]
        : [
            const Color(0xff302923),
            CafeWorld.sage,
            const Color(0xff865447),
          ][finish];
    final axisY = y - .005;
    CafePoint along(double offset) => CafePoint(x + offset, axisY, z);
    final sides = reducedDetail ? 10 : 14;
    const grip = Color(0xff34302c);
    const gold = Color(0xffb49760);
    _rod(along(-.110), along(.056), .009, barrel, sides: sides);
    _rod(along(.055), along(.086), .007, grip, sides: sides);
    _rod(along(-.106), along(-.102), .0094, gold, sides: sides);
    _rod(along(.051), along(.057), .0095, gold, sides: sides);
    _rod(along(.067), along(.070), .0073, gold, sides: sides);
    if (display) {
      _rod(
        along(-.095) + const CafePoint(0, .009, 0),
        along(-.039) + const CafePoint(0, .010, 0),
        .002,
        gold,
        sides: 6,
      );
    }
    _oval(
      along(-.108),
      const CafePoint(.008, .009, .009),
      barrel,
      segments: sides,
      rings: 4,
    );
    final nibRoot = CafePoint(x + .082, axisY + .005, z);
    final nibTip = CafePoint(x + .124, axisY + .0008, z);
    final ridge = CafePoint(x + .097, axisY + .004, z);
    for (final (sign, color) in [
      (-1.0, const Color(0xffcdb379)),
      (1.0, const Color(0xffa88754)),
    ]) {
      faces.add(
        CafeFace(
          [
            nibRoot,
            CafePoint(x + .084, axisY + .002, z + sign * .005),
            CafePoint(x + .102, axisY + .0015, z + sign * .004),
            nibTip,
            ridge,
          ],
          color,
          doubleSided: true,
          target: _target,
          part: 'pen.nib',
        ),
      );
    }
    _rod(
      ridge + const CafePoint(0, .00055, 0),
      nibTip + const CafePoint(-.001, .00055, 0),
      .00048,
      grip,
      sides: 4,
    );
  }

  void _vaseItem(
    String id,
    String label,
    double x,
    double bottom,
    double z, {
    required Rect support,
    bool compact = false,
    int defaultFinish = 0,
  }) {
    final scale = compact ? .65 : 1.0;
    double height(double offset) => bottom + offset * scale;
    List<(double, double)> profile(List<(double, double)> rings) => [
      for (final (y, r) in rings) (height(y), r * scale),
    ];
    _object(
      id,
      label,
      CafeObjectKind.prop,
      CafePoint(x, bottom, z),
      () {
        final glaze = const [
          Color(0xffbdb09a),
          Color(0xffab806a),
          Color(0xff82917e),
        ][space.finish(id, fallback: defaultFinish)];
        final sides = reducedDetail || compact ? 12 : 18;
        _turned(
          x,
          z,
          profile([(-.0015, .038), (.013, .043), (.024, .044)]),
          const Color(0xff92765f),
          sides: sides,
          part: 'vase.foot',
        );
        _turned(
          x,
          z,
          profile([
            (.020, .044),
            (.035, .054),
            (.071, .062),
            (.106, .057),
            (.124, .045),
            (.139, .036),
            (.144, .036),
            (.146, .032),
            (.142, .028),
            (.126, .028),
          ]),
          glaze,
          sides: sides,
          part: 'vase.glaze',
        );
        cylinder(
          x,
          height(.123),
          z,
          .028 * scale,
          .006 * scale,
          const Color(0xff584b3b),
          sides: sides,
        );
        if (space.state(id)) {
          final heightAtSoil = height(.123);
          final leaves = const [
            (Color(0xff556b51), Color(0xff74866a)),
            (Color(0xff996c54), Color(0xffb38468)),
            (Color(0xffa4a078), Color(0xffc0b98c)),
          ][space.accent(id)];
          final accent = space.accent(id);
          final stems = switch (accent) {
            1 => const [
              (.25, .095, .11, 4),
              (2.1, .063, .16, 5),
              (4.52, .082, .12, 4),
            ],
            2 => const [
              (.50, .028, .26, 3),
              (2.6, .043, .31, 3),
              (4.32, .060, .23, 3),
            ],
            _ => const [
              (.55, .068, .20, 4),
              (2.70, .051, .24, 3),
              (4.85, .083, .16, 4),
            ],
          };
          for (final (turn, reach, height, count) in stems) {
            final direction = CafePoint(math.cos(turn), 0, math.sin(turn));
            final origin =
                CafePoint(x, heightAtSoil, z) + direction * (.009 * scale);
            CafePoint stem(double t) =>
                origin +
                direction * (reach * t * t * scale) +
                CafePoint(0, t * height * scale, 0);
            for (var i = 0; i < 3; i++) {
              _rod(
                stem(i / 3),
                stem((i + 1) / 3),
                (.0020 - i * .0004) * scale,
                const Color(0xff657053),
                sides: 5,
              );
            }
            for (var i = 0; i < count; i++) {
              final base = stem(.35 + i * .19);
              final angle = turn + (i.isEven ? .95 : -1.15);
              final side = CafePoint(-math.sin(angle), .24, math.cos(angle));
              final length = ((accent == 2 ? .040 : .071) - i * .006) * scale;
              final tip =
                  base +
                  CafePoint(
                    math.cos(angle) * length,
                    (.020 + i * .003) * scale,
                    math.sin(angle) * length,
                  );
              final middle =
                  CafePoint.lerp(base, tip, .48) + const CafePoint(0, .010, 0);
              final edge = side * ((.018 - i * .0014) * scale);
              for (final (sign, color) in [(-1, leaves.$1), (1, leaves.$2)]) {
                final shoulder = middle + edge * sign.toDouble();
                for (final points in [
                  [base, shoulder, middle],
                  [shoulder, tip, middle],
                ]) {
                  faces.add(
                    CafeFace(
                      points,
                      color,
                      doubleSided: true,
                      target: _target,
                      part: 'vase.leaf',
                    ),
                  );
                }
              }
              if (!reducedDetail && !compact) {
                _rod(
                  base,
                  middle + const CafePoint(0, .0008, 0),
                  .00045,
                  const Color(0xff989577),
                  sides: 3,
                );
              }
            }
          }
        }
      },
      support: support,
      defaultFinish: defaultFinish,
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: .13 * scale,
        height: .13 * scale,
      ),
    );
  }

  void _chairItem(
    String id,
    String label,
    double x,
    double z, {
    double angle = 0,
    bool padded = false,
    required CafeSeat seat,
  }) {
    _object(
      id,
      label,
      CafeObjectKind.floor,
      CafePoint(x, 0, z),
      () => _chair(
        x,
        z,
        angle: angle,
        padded: space.state(id, fallback: padded),
      ),
      yaw: angle,
      seat: seat,
      defaultState: padded,
    );
  }

  void _tableItem(
    String id,
    String label,
    CafeSeat seat,
    void Function(Rect) props,
  ) {
    final bounds = CafeWorld.tableBounds(seat);
    _object(
      id,
      label,
      CafeObjectKind.floor,
      CafePoint(bounds.center.dx, 0, bounds.center.dy),
      () {
        _writingSurface(bounds, target: CafeTarget.forSeat(seat));
        _target = CafeTarget.forSeat(seat);
        props(bounds.deflate(.015));
        _target = null;
      },
    );
  }

  void _rotateItemFaces(int start, CafePoint center, double angle) {
    if (angle == 0) return;
    final c = math.cos(angle), s = math.sin(angle);
    CafePoint rotate(CafePoint p) =>
        CafePoint(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
    for (final f in faces.skip(start)) {
      for (var i = 0; i < f.points.length; i++) {
        f.points[i] = center + rotate(f.points[i] - center);
        if (f.vertexNormals != null) {
          f.vertexNormals![i] = rotate(f.vertexNormals![i]);
        }
      }
    }
  }
}
