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
    final focusedNote = id == 'desk.window.book';
    final width = writingDesk && blank
        ? (focusedNote ? windowNotebookWidth : .302)
        : .43;
    final depth = writingDesk && blank
        ? (focusedNote ? windowNotebookDepth : .210)
        : .30;
    final w = math.cos(angle).abs() * width + math.sin(angle).abs() * depth;
    final d = math.sin(angle).abs() * width + math.cos(angle).abs() * depth;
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
      final id = recentBookIndex == null && daily != null
          ? CafeWorld.dailyBookId
          : CafeWorld.sourceBookId;
      final index = recentBookIndex ?? daily;
      final width = compactWritingDesk ? .180 : .197;
      final length = compactWritingDesk ? .240 : .215;
      final position = space.poses.containsKey(id)
          ? null
          : [
                  if (compactWritingDesk) Offset(-4.09, z - .16),
                  if (compactWritingDesk) Offset(-3.80, z - .45),
                  Offset(-3.966, z + .273),
                  Offset(-4.055, z + .273),
                  Offset(-3.966, z + .46),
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

  void _deskDiary(double z, Rect support) {
    const id = CafeWorld.diaryId;
    // A small linen-bound diary rests alongside the writing notebook.
    // Place it only on a clear part of the existing personalised desk.
    const width = .105, depth = .146;
    final positions = <Offset>[
      Offset(-3.98, z + .11),
      Offset(-4.10, z + .15),
      Offset(-4.21, z + .18),
      Offset(-3.67, z - .47),
      Offset(-3.68, z + .39),
      Offset(-3.81, z - .58),
      Offset(-3.76, z + .57),
      for (var x = support.right - .08; x > support.left + .08; x -= .045)
        for (var dz = .14; dz < support.height / 2 - .07; dz += .045) ...[
          Offset(x, z - dz),
          Offset(x, z + dz),
        ],
    ];
    final position = positions
        .where((p) => _deskBookFits(id, p, depth + .018, width, support))
        .firstOrNull;
    if (position == null) return;
    final x = position.dx, zz = position.dy;
    final y = .759;
    _object(
      id,
      '다이어리 · 달력',
      CafeObjectKind.prop,
      CafePoint(x, y, zz),
      () {
        const cover = Color(0xff71685b);
        const edge = Color(0xffb6a690);
        box(x, y + .002, zz, depth, .004, width, cover);
        box(
          x,
          y + .011,
          zz,
          depth - .008,
          .014,
          width - .009,
          const Color(0xffe7dac3),
          surface: CafeSurface.paper,
        );
        box(x, y + .020, zz, depth, .004, width, cover);
        box(
          x,
          y + .011,
          zz + width / 2 - .004,
          depth,
          .022,
          .008,
          const Color(0xff52483e),
        );
        // An inset foil calendar mark, two ruled rows and a ribbon bookmark.
        final top = y + .0222;
        box(x - .008, top, zz, .056, .0007, .047, edge);
        box(x - .008, top + .0006, zz, .051, .0006, .041, cover);
        for (var row = 0; row < 3; row++) {
          for (var column = 0; column < 4; column++) {
            box(
              x - .027 + row * .014,
              top + .0013,
              zz - .013 + column * .0087,
              .005,
              .0005,
              .005,
              edge,
            );
          }
        }
        box(
          x + .074,
          y + .008,
          zz - .024,
          .018,
          .002,
          .008,
          const Color(0xff9a695e),
        );
      },
      support: support,
      footprint: Rect.fromCenter(
        center: position,
        width: depth + .018,
        height: width,
      ),
      type: CafeItemType.fixture,
    );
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
      Radius.circular(
        (writingDesk ? .06 : CafeLayout.writingTableRadius) - .015,
      ),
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
        final modeled = _model(
          writingDesk ? CafeModel.deskClosedBook : CafeModel.closedBook,
          CafePoint(x, bottom, side),
          CafePoint(width, height, length),
          tint: Color.lerp(const Color(0xffffffff), color, .34)!,
        );
        if (!modeled) {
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
        }
        final spineX = x + width / 2 - .003;
        if (!modeled) {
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
        }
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
        final bookmarked = writingDesk && space.home.lineBookmark != null;
        if (bookmarked) _bookLineBookmark(x, top, side, width, length);
        if (!space.state(id)) return;
        final labelDepth =
            width *
            (bookmarked
                ? .18
                : writingDesk
                ? .24
                : .33);
        final labelX = bookmarked ? x - width * .26 : x;
        final labelWidth = length * .39;
        _deskBookTitle(
          [
            CafePoint(labelX + labelDepth, top + .0006, side + labelWidth),
            CafePoint(labelX + labelDepth, top + .0006, side - labelWidth),
            CafePoint(labelX - labelDepth, top + .0006, side - labelWidth),
            CafePoint(labelX - labelDepth, top + .0006, side + labelWidth),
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

  CafeModel _penModel(CafeDeskPen pen) => switch (pen) {
    CafeDeskPen.fountain => CafeModel.fountainPen,
    CafeDeskPen.pencil => CafeModel.pencil,
    CafeDeskPen.ballpoint => CafeModel.hexPen,
    CafeDeskPen.smooth => CafeModel.smoothPen,
    CafeDeskPen.gel => CafeModel.gelPen,
    CafeDeskPen.light => CafeModel.lightPen,
  };

  bool _modeledPen(
    CafeDeskPen pen,
    CafePoint tip,
    CafePoint end,
    double width,
  ) => _model(
    _penModel(pen),
    tip,
    CafePoint(width, (end - tip).length, width),
    axis: end - tip,
    component: switch (pen) {
      CafeDeskPen.fountain => 'pen.nib',
      CafeDeskPen.pencil => 'pen.pencil',
      _ => 'pen.ballpoint',
    },
  );

  bool _modeledPenOnDesk(CafeDeskPen pen, double x, double y, double z) {
    final diameter = writingDesk
        ? _deskPenDiameter(pen)
        : pen == CafeDeskPen.fountain
        ? .020
        : .015;
    final halfLength = writingDesk ? _deskPenLength(pen) / 2 : .121;
    return _modeledPen(
      pen,
      CafePoint(x + halfLength, y, z),
      CafePoint(x - halfLength, y, z),
      diameter,
    );
  }

  void _deskPenShape(CafeDeskPen pen, double x, double y, double z) {
    if (_modeledPenOnDesk(pen, x, y, z)) return;
    switch (pen) {
      case CafeDeskPen.fountain:
        _fountainPen(x, y, z, display: true);
      case CafeDeskPen.pencil:
        _pencil(x, y - .003, z);
      default:
        _ballpointPen(x, y - .004, z, preset: pen);
    }
  }

  double _deskPenLength(CafeDeskPen pen) => switch (pen) {
    CafeDeskPen.ballpoint => .142,
    CafeDeskPen.smooth => .143,
    CafeDeskPen.gel => .144,
    CafeDeskPen.fountain => .146,
    CafeDeskPen.light => .140,
    CafeDeskPen.pencil => .165,
  };

  double _deskPenDiameter(CafeDeskPen pen) => switch (pen) {
    CafeDeskPen.ballpoint => .012,
    CafeDeskPen.smooth || CafeDeskPen.gel => .014,
    CafeDeskPen.fountain => .015,
    CafeDeskPen.light => .011,
    CafeDeskPen.pencil => .008,
  };

  void _deskPenHolder(double deskZ, Rect support) {
    final x = compactWritingDesk
        ? -3.84
        : writingDesk
        ? -3.935
        : -4.130;
    const y = .752, baseRadius = .043;
    final zScale = writingDesk ? .140 / .086 : 1.0;
    final z =
        deskZ -
        (compactWritingDesk
            ? .268
            : writingDesk
            ? .295
            : .318);
    final center = CafePoint(x, y, z);
    final desk = _target;
    _target = CafeTarget.stationery;
    _object(
      CafeWorld.penTrayId,
      writingDesk ? '펜통' : '필기구 고르기',
      CafeObjectKind.prop,
      center,
      () {
        final ceramic = writingDesk
            ? const Color(0xff87938c)
            : const Color(0xffdfcfb3);
        if (!_model(
          const [
            CafeModel.penHolder,
            CafeModel.penHolderOak,
            CafeModel.penHolderCeladon,
          ][writingDesk ? space.penHolderIndex : 0],
          center,
          CafePoint(baseRadius * 2 * zScale, .080, baseRadius * 2),
          turn: math.pi / 2,
          tint: const Color(0xffffffff),
        )) {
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
            zScale: zScale,
          );
        }
        final spares = writingDesk
            ? CafeDeskPen.displayOrder.where((pen) => pen != space.deskPen)
            : space.spareDeskPens;
        for (final (index, pen) in spares.indexed) {
          final turn = index * 2.4;
          final dx = math.cos(turn), dz = math.sin(turn);
          // Fixed slots keep the other pens in place when one is taken out.
          // Stagger the feet in depth and fan the caps across the long axis
          // of the holder so a front-facing view exposes every barrel.
          final slot = CafeDeskPen.displayOrder.indexOf(pen);
          final side = slot - 2.5;
          final depth = slot.isEven ? .011 : -.011;
          final leanDepth = slot.isEven ? .065 : -.065;
          final foot =
              center +
              (writingDesk
                  ? CafePoint(depth, .010, side * .009)
                  : CafePoint(dx * .010, .019, dz * .010));
          final cap = writingDesk
              ? foot +
                    CafePoint(leanDepth, 1, side * .095).normalized *
                        _deskPenLength(pen)
              : center +
                    CafePoint(dx * .028, .181 + (index % 3) * .009, dz * .028);
          final radius = writingDesk
              ? _deskPenDiameter(pen) / 2
              : pen == CafeDeskPen.fountain
              ? .008
              : .0063;
          final metal = pen == CafeDeskPen.fountain
              ? CafeWorld.brass
              : const Color(0xffa29a8b);
          void drawPen() {
            if (_modeledPen(pen, foot, cap, radius * 2.16)) return;
            CafePoint p(double t) => CafePoint.lerp(foot, cap, t);
            final sides = reducedDetail || pen == CafeDeskPen.ballpoint
                ? 6
                : 10;
            _rod(
              foot,
              pen == CafeDeskPen.pencil ? p(.94) : cap,
              radius,
              Color(pen.barrelColor),
              sides: sides,
            );
            _rod(p(.73), p(.77), radius + .0008, metal, sides: sides);
            if (pen == CafeDeskPen.pencil) {
              _rod(
                p(.94),
                cap,
                radius * .85,
                const Color(0xffb67868),
                sides: sides,
              );
            } else {
              final clip = CafePoint(dx * radius, 0, dz * radius);
              _rod(p(.77) + clip, p(.96) + clip, .0019, metal, sides: 5);
            }
          }

          _object(
            writingDesk
                ? CafeWorld.deskPenId(pen)
                : CafeWorld.sparePenId(index),
            writingDesk ? pen.label : '${pen.label} 꺼내기',
            CafeObjectKind.prop,
            CafePoint.lerp(foot, cap, .82),
            drawPen,
            type: CafeItemType.pencil,
          );
        }
      },
      support: support,
      footprint: Rect.fromCenter(
        center: Offset(x, z),
        width: .086,
        height: .086 * zScale,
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
        if (_modeledPenOnDesk(
          fountain ? space.deskPen : CafeDeskPen.pencil,
          x,
          y,
          z,
        )) {
          _rotateItemFaces(start, CafePoint(x, y, z), angle);
          return;
        }
        if (fountain) {
          switch (space.deskPen) {
            case CafeDeskPen.fountain:
              _fountainPen(x, y, z);
            case CafeDeskPen.pencil:
              _pencil(x, y - .006, z);
            default:
              _ballpointPen(x, y - .005, z, preset: space.deskPen);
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

  void _ballpointPen(
    double x,
    double y,
    double z, {
    CafeDeskPen preset = CafeDeskPen.ballpoint,
  }) {
    const metal = Color(0xffa8a3a0);
    final barrel = Color(preset.barrelColor);
    final hexagonal = preset == CafeDeskPen.ballpoint;
    final sides = hexagonal
        ? 6
        : reducedDetail
        ? 8
        : 12;
    final start = faces.length;
    CafePoint at(double dx) => CafePoint(x + dx, y, z);
    _rod(at(-.109), at(.081), .0062, barrel, sides: sides);
    if (hexagonal) {
      _rod(at(-.117), at(-.087), .0067, const Color(0xff303033), sides: sides);
    } else {
      _rod(at(-.122), at(-.105), .0035, metal, sides: sides);
    }
    if (preset == CafeDeskPen.gel) {
      _rod(at(.034), at(.073), .0065, const Color(0xffb5a8bf), sides: sides);
    }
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
        ? Color(CafeDeskPen.fountain.barrelColor)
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

  void _deskVaseFlowers(CafePoint root, double scale) {
    const stems = [
      (CafePoint(.025, .225, -.039), Color(0xfff7e8d1), .035),
      (CafePoint(-.032, .288, .009), Color(0xffebc2bd), .039),
      (CafePoint(.021, .196, .055), Color(0xfff2ead7), .030),
    ];
    for (final (index, (tip, petal, radius)) in stems.indexed) {
      final start = root + CafePoint((index - 1) * .006 * scale, 0, 0);
      CafePoint at(double t) =>
          start + CafePoint(tip.x * t * t, tip.y * t, tip.z * t * t) * scale;
      final segments = reducedDetail ? 2 : 4;
      for (var i = 0; i < segments; i++) {
        _rod(
          at(i / segments),
          at((i + 1) / segments),
          (.0024 - i * .0003) * scale,
          const Color(0xff697b55),
          sides: reducedDetail ? 4 : 5,
        );
      }
      for (final (t, direction) in [(.38, -1.0), (.64, 1.0)]) {
        final base = at(t);
        final end =
            base +
            CafePoint(.045 * direction, .029, .021 * (index - 1)) * scale;
        final ridge =
            CafePoint.lerp(base, end, .52) + CafePoint(0, .008 * scale, 0);
        final edge = const CafePoint(0, 0, .018) * scale;
        for (final (side, color) in [
          (-1.0, const Color(0xff829771)),
          (1.0, const Color(0xff607c56)),
        ]) {
          final shoulder = ridge + edge * side;
          faces.add(
            CafeFace(
              [base, shoulder, ridge],
              color,
              part: 'vase.leaf',
              doubleSided: true,
            ),
          );
          faces.add(
            CafeFace(
              [ridge, shoulder, end],
              color,
              part: 'vase.leaf',
              doubleSided: true,
            ),
          );
        }
      }
      final flower = at(1);
      // Angled flower heads with a curved petal surface, not a flat decal.
      final normal = CafePoint(
        .76,
        .52 + index * .08,
        (index - 1) * .25,
      ).normalized;
      final across = normal.cross(const CafePoint(0, 1, 0)).normalized;
      final up = across.cross(normal).normalized;
      final r = radius * scale;
      final count = reducedDetail ? 6 : 9;
      for (var i = 0; i < count; i++) {
        final theta = i * math.pi * 2 / count + index * .7;
        final radial = across * math.cos(theta) + up * math.sin(theta);
        final tangent = across * -math.sin(theta) + up * math.cos(theta);
        final inner = flower + radial * (r * .18);
        final ridge = flower + radial * (r * .66) + normal * (r * .15);
        final shoulderA = ridge + tangent * (r * .28);
        final shoulderB = ridge - tangent * (r * .28);
        final tip = flower + radial * r + normal * (r * .04);
        final shade = Color.lerp(
          petal,
          const Color(0xffb8826e),
          .17 + (i % 3) * .035,
        )!;
        if (reducedDetail) {
          faces.add(
            CafeFace(
              [inner, shoulderA, tip],
              shade,
              part: 'vase.flower',
              doubleSided: true,
            ),
          );
          faces.add(
            CafeFace(
              [inner, tip, shoulderB],
              petal,
              part: 'vase.flower',
              doubleSided: true,
            ),
          );
          continue;
        }
        faces.add(
          CafeFace(
            [inner, shoulderA, ridge],
            shade,
            part: 'vase.flower',
            doubleSided: true,
          ),
        );
        faces.add(
          CafeFace(
            [inner, ridge, shoulderB],
            petal,
            part: 'vase.flower',
            doubleSided: true,
          ),
        );
        faces.add(
          CafeFace(
            [ridge, shoulderA, tip],
            petal,
            part: 'vase.flower',
            doubleSided: true,
          ),
        );
        faces.add(
          CafeFace(
            [ridge, tip, shoulderB],
            Color.lerp(petal, const Color(0xffffffff), .18)!,
            part: 'vase.flower',
            doubleSided: true,
          ),
        );
      }
      _oval(
        flower + normal * (r * .12),
        CafePoint(r * .18, r * .18, r * .18),
        const Color(0xffc7a26b),
        segments: reducedDetail ? 6 : 8,
        rings: reducedDetail ? 2 : 3,
      );
    }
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
    final scale = compact ? (writingDesk ? .72 : .65) : 1.0;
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
        if (!_model(
          CafeModel.budVase,
          CafePoint(x, bottom, z),
          CafePoint(.124 * scale, .146 * scale, .124 * scale),
          tint: const [
            Color(0xffffffff),
            Color(0xffdab09e),
            Color(0xffaabcaa),
          ][space.finish(id, fallback: defaultFinish)],
        )) {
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
        }
        if (space.state(id)) {
          final heightAtSoil = height(.123);
          final accent = space.accent(id);
          if (compact && writingDesk && accent == 0) {
            _deskVaseFlowers(CafePoint(x, heightAtSoil, z), scale);
            return;
          }
          final branch = switch (accent) {
            1 => CafeModel.ornamentalGrass,
            2 => CafeModel.reedClump,
            _ => CafeModel.floralSprig,
          };
          final root = CafePoint(x, heightAtSoil, z);
          if (_model(
            branch,
            root,
            CafePoint(.16 * scale, (.24 + .024 * accent) * scale, .12 * scale),
            turn: accent * 1.37,
            tint: const [
              Color(0xffffffff),
              Color(0xffd7ab8e),
              Color(0xffe4dcc5),
            ][accent],
            doubleSided: true,
          )) {
            if (branch == CafeModel.floralSprig) {
              // Keep the fine stem visible from the mouth of the vase even
              // when downsampling the flower card's narrow painted pixels.
              final elbow = root + CafePoint(.009, .092, -.002) * scale;
              _rod(
                root,
                elbow,
                .0018 * scale,
                const Color(0xff77724c),
                sides: 5,
              );
              _rod(
                elbow,
                root + CafePoint(.029, .219, -.005) * scale,
                .0012 * scale,
                const Color(0xff898258),
                sides: 5,
              );
            }
            return;
          }
          final leaves = const [
            (Color(0xff556b51), Color(0xff74866a)),
            (Color(0xff996c54), Color(0xffb38468)),
            (Color(0xffa4a078), Color(0xffc0b98c)),
          ][space.accent(id)];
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
    final bounds = CafeWorld.tableBounds(seat, compact: compactWritingDesk);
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
