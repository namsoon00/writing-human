part of 'cafe_world.dart';

extension CafeHomeGeometry on CafeWorld {
  /// The paper and folded ribbon are attached to the closed book's mesh.
  void _bookLineBookmark(
    double x,
    double top,
    double z,
    double width,
    double length,
  ) {
    final near = x + width / 2 + .002;
    final far = near - width * .55;
    final half = length * .45;
    final front = top + .0035;
    final back = top + .012;
    final paper = [
      CafePoint(near, front, z + half),
      CafePoint(near, front, z - half),
      CafePoint(far, back, z - half),
      CafePoint(far, back, z + half),
    ];
    _object(
      CafeWorld.lineBookmarkId,
      '남긴 한 줄의 원문 펼치기',
      CafeObjectKind.prop,
      CafePoint((near + far) / 2, (front + back) / 2, z),
      () {
        final underside = paper
            .map((p) => CafePoint(p.x, p.y - .0015, p.z))
            .toList();
        const edge = Color(0xffbda481);
        faces.add(
          CafeFace(
            underside.reversed.toList(),
            const Color(0xffe2d0ad),
            doubleSided: true,
          ),
        );
        for (var i = 0; i < paper.length; i++) {
          final next = (i + 1) % paper.length;
          quad(
            paper[i],
            paper[next],
            underside[next],
            underside[i],
            edge,
            doubleSided: true,
          );
        }
        faces.add(
          CafeFace(
            paper,
            CafeWorld.cream,
            part: 'ritual.print',
            surface: CafeSurface.artwork,
            unlit: true,
            textureCoordinates: [
              const Offset(0, 1 / CafeWorld.letterRows),
              const Offset(1, 1 / CafeWorld.letterRows),
              Offset(1, 0),
              Offset.zero,
            ],
          ),
        );
        // A cloth ribbon slips around the fore edge and into the page block.
        final ribbonZ = z - half * .70;
        final ribbonHalf = length * .045;
        final fold = [
          CafePoint(near - .016, front - .002, ribbonZ),
          CafePoint(near + .006, front - .002, ribbonZ),
          CafePoint(near + .008, top - .005, ribbonZ),
          CafePoint(near + .007, top - .029, ribbonZ),
          CafePoint(near - .007, top - .031, ribbonZ),
        ];
        const ribbonColor = Color(0xffa26141);
        final ribbonStart = faces.length;
        for (var i = 0; i < fold.length - 1; i++) {
          CafePoint side(CafePoint p, double offset) =>
              CafePoint(p.x, p.y, p.z + offset);
          quad(
            side(fold[i], ribbonHalf),
            side(fold[i], -ribbonHalf),
            side(fold[i + 1], -ribbonHalf),
            side(fold[i + 1], ribbonHalf),
            ribbonColor,
            surface: CafeSurface.cord,
            doubleSided: true,
          );
        }
        for (final face in faces.skip(ribbonStart)) {
          face.materialTint = ribbonColor;
        }
      },
      type: CafeItemType.fixture,
    );
  }

  /// A tent card has its own opaque paper face and retained UVs, not an overlay.
  void _sentenceCard(
    String id,
    double x,
    double y,
    double z,
    Rect support, {
    int row = 0,
    bool wide = false,
    bool lineBookmark = false,
    bool flat = false,
  }) {
    _object(
      id,
      lineBookmark
          ? '내가 남긴 한 줄'
          : row == 1
          ? '이번 주의 쪽지'
          : '오늘의 문장',
      CafeObjectKind.prop,
      CafePoint(x, y, z),
      () {
        final w = flat
            ? .380
            : lineBookmark
            ? .332
            : wide
            ? .222
            : .26;
        final h = lineBookmark
            ? .177
            : wide
            ? .107
            : .17;
        if (wide && !flat) {
          if (!_model(
            CafeModel.cardStand,
            CafePoint(x - .036, y - .002, z),
            CafePoint(w * .62, h * .77, .104),
            turn: math.pi / 2,
          )) {
            _roundedSlab(
              x - .015,
              z,
              .144,
              w + .025,
              top: y + .014,
              thickness: .016,
              radius: .012,
              color: CafeWorld.dark,
              surface: CafeSurface.walnut,
            );
          }
        }
        final foot = flat ? .755 : y + (wide ? .014 : 0);
        final points = [
          CafePoint(x + .035, foot, z + w / 2),
          CafePoint(x + .035, foot, z - w / 2),
          CafePoint(
            x - (flat ? .044 : .025),
            foot + (flat ? .008 : h),
            z - w / 2,
          ),
          CafePoint(
            x - (flat ? .044 : .025),
            foot + (flat ? .008 : h),
            z + w / 2,
          ),
        ];
        final modeledCard = _model(
          CafeModel.sourceCard,
          CafePoint(x - (flat ? .004 : .014), foot - .004, z),
          CafePoint(w, flat ? .006 : h * .95, flat ? .078 : .105),
          turn: math.pi / 2,
        );
        if (flat && !modeledCard) {
          box(x - .004, .7515, z, .079, .006, w, const Color(0xffd5c5a8));
        }
        faces.add(
          CafeFace(
            points,
            CafeWorld.cream,
            part: 'ritual.print',
            surface: CafeSurface.artwork,
            unlit: wide,
            textureCoordinates: [
              Offset(0, (row + 1) / CafeWorld.letterRows),
              Offset(1, (row + 1) / CafeWorld.letterRows),
              Offset(1, row / CafeWorld.letterRows),
              Offset(0, row / CafeWorld.letterRows),
            ],
          ),
        );
        if (!flat && !modeledCard) {
          final top = points.skip(2).toList();
          faces.add(
            CafeFace(
              [
                top[1],
                top[0],
                CafePoint(x - .085, foot, z - w / 2),
                CafePoint(x - .085, foot, z + w / 2),
              ],
              const Color(0xffe0d5bd),
              doubleSided: true,
            ),
          );
          if (!wide) {
            _rod(points[0], points[1], .0012, CafeWorld.brass, sides: 6);
          }
        }
      },
      support: support,
      footprint: Rect.fromCenter(
        center: Offset(x - (flat ? .004 : .025), z),
        width: flat
            ? .081
            : wide
            ? .145
            : .12,
        height: flat
            ? .385
            : lineBookmark
            ? .357
            : wide
            ? .247
            : .26,
      ),
    );
  }

  void _deskLamp(String id, double x, double z, Rect support) {
    _object(
      id,
      '필사 스탠드',
      CafeObjectKind.prop,
      CafePoint(x, .77, z),
      () {
        final gain = space.light(id);
        final close = id == 'lamp.desk.window';
        final modelHeight = close ? .325 : .435;
        final modelWidth = close ? .141 : .157;
        final base = close && compactWritingDesk ? .759 : .753;
        final modelBase = base + (close && !reducedDetail ? .006 : 0);
        final finish = space.finish(id);
        final ceramic = const [
          Color(0xffb49670),
          Color(0xff62554d),
          Color(0xff7a8c79),
        ][finish];
        if (_model(
          CafeModel.deskLamp,
          CafePoint(x, modelBase, z),
          CafePoint(modelWidth, modelHeight, modelWidth),
          tint: const [
            Color(0xffffffff),
            Color(0xffaaa4a4),
            Color(0xffb8c9b7),
          ][finish],
          tintAt: close
              ? (point, normal) => point.y > modelHeight * .70
                    ? (gain > 0
                          ? const Color(0xfff2e7d7)
                          : const Color(0xffdfd7ca))
                    : Color.lerp(const Color(0xffffffff), ceramic, .38)!
              : null,
        )) {
          if (close) {
            // A rounded, grounded ceramic foot and the shallow underside of
            // the shade make the model legible at a seated eye level.
            if (!reducedDetail) {
              _turned(
                x,
                z,
                [
                  (base, .043),
                  (base + .002, .052),
                  (base + .006, .052),
                  (base + .008, .044),
                ],
                ceramic,
                sides: 20,
                part: 'lamp.base',
              );
            }
            final lip = modelBase + modelHeight * .707;
            _turned(
              x,
              z,
              reducedDetail
                  ? [(lip - .002, .067), (lip + .001, .069)]
                  : [
                      (lip - .003, .060),
                      (lip - .002, .069),
                      (lip + .002, .069),
                      (lip + .003, .064),
                      (lip + .003, .060),
                    ],
              const Color(0xffb49670),
              sides: reducedDetail ? 12 : 24,
              part: 'lamp.shade.rim',
            );
            cylinder(
              x,
              lip - .001,
              z,
              .027,
              .003,
              gain > 0 ? const Color(0xfff2deb6) : const Color(0xffb9ac97),
              sides: reducedDetail ? 8 : 16,
              unlit: gain > 0,
            );
            if (!reducedDetail) {
              _oval(
                CafePoint(x + .035, base + .015, z + .012),
                const CafePoint(.005, .004, .005),
                const Color(0xff6f5238),
                segments: 8,
                rings: 4,
              );
            }
            pendantLights.add(CafePoint(x, lip - .018, z));
            pendantGains.add(gain * .39);
          } else {
            final lamp = CafePoint(x, modelBase + modelHeight * .81, z);
            cylinder(
              lamp.x,
              lamp.y,
              lamp.z,
              .026,
              .008,
              gain > 0 ? const Color(0xffefd5aa) : const Color(0xffbeac91),
              sides: 12,
              unlit: gain > 0,
            );
            pendantLights.add(lamp);
            pendantGains.add(gain * .48);
          }
          return;
        }
        final sides = reducedDetail ? 12 : 20;
        const bronze = Color(0xff806346);
        const shadeColors = [
          Color(0xffa78658),
          Color(0xff514943),
          Color(0xff718071),
        ];
        final enamel = shadeColors[space.finish(id)];
        final elbow = CafePoint(x, close ? .995 : 1.06, z);
        final crown = CafePoint(
          x + .096,
          close ? 1.120 : 1.205,
          z + (close ? .045 : 0),
        );
        final lip = crown.y - .072;
        _turned(
          x,
          z,
          [
            (.7525, .055),
            (.759, .065),
            (.777, .067),
            (.788, .060),
            (.793, .046),
            (.793, .015),
          ],
          enamel,
          sides: sides,
          part: 'lamp.base',
        );
        _turned(
          x,
          z,
          [(.786, .016), (.800, .016), (.808, .009)],
          bronze,
          sides: 10,
        );
        _rod(CafePoint(x, .799, z), elbow, .0057, bronze, sides: 10);
        _oval(
          elbow,
          const CafePoint(.012, .012, .012),
          bronze,
          segments: 8,
          rings: 4,
        );
        _rod(elbow, crown, .0057, bronze, sides: 10);
        _turned(
          crown.x,
          crown.z,
          [
            (lip, .072),
            (lip + .008, .075),
            (lip + .023, .066),
            (lip + .045, .047),
            (lip + .058, .031),
            (crown.y, .016),
            (crown.y + .003, .008),
          ],
          enamel,
          sides: sides,
          part: 'lamp.shade',
        );
        _turned(
          crown.x,
          crown.z,
          [
            (lip + .047, .008),
            (lip + .047, .026),
            (lip + .025, .056),
            (lip + .004, .067),
            (lip, .072),
          ],
          const Color(0xffdfc5a2),
          sides: sides,
          part: 'lamp.lining',
        );
        _turned(
          crown.x,
          crown.z,
          [
            (lip + .020, .002),
            (lip + .022, .012),
            (lip + .030, .018),
            (lip + .040, .015),
            (lip + .051, .007),
          ],
          gain == 0 ? const Color(0xffbfb4a1) : const Color(0xffffdfad),
          sides: 10,
          part: 'lamp.bulb',
          unlit: gain > 0,
        );
        pendantLights.add(CafePoint(crown.x, lip - .017, crown.z));
        pendantGains.add(gain * (close ? .42 : .48));
      },
      type: CafeItemType.lamp,
      support: support,
      footprint: Rect.fromCenter(center: Offset(x, z), width: .14, height: .14),
    );
  }

  /// All rain is in the same garden coordinates used through the windows.
  Iterable<CafeFace> _rainWindowFaces(CafeCamera camera, double time) sync* {
    final random = math.Random(612);
    CafePoint room(CafePoint p) =>
        courtyard ? p : CafePoint(-p.z, p.y, p.x + 7.4);
    // Fine exterior streaks; walls and plants occlude them normally.
    if (courtyard) {
      for (var i = 0; i < 100; i++) {
        final region = walkBounds.deflate(.12);
        final cx = camera.position.x.clamp(
              region.left + 4.1,
              region.right - 4.1,
            ),
            cz = camera.position.z.clamp(region.top + 2.4, region.bottom - 2.4);
        final x = cx - 4.1 + random.nextDouble() * 8.2,
            z = cz - 2.4 + random.nextDouble() * 4.8;
        final y = (random.nextDouble() * 3.6 - time * 1.25) % 3.6;
        final a = room(CafePoint(x, y, z)),
            b = room(CafePoint(x + .014, y + .10, z));
        final side = camera.right * .0016;
        yield CafeFace(
          [a - side, a + side, b + side, b - side],
          const Color(0x6599b7c3),
          unlit: true,
          doubleSided: true,
        );
      }
    }
    if (courtyard) return;
    // Deterministic beads live on the outside face of existing window panes.
    for (var i = 0; i < 90; i++) {
      final z = -4.35 + random.nextDouble() * 8.8;
      if (z.abs() < 2.2) continue; // Rain stays on the two glazed side bays.
      final yy = .72 + random.nextDouble() * 2.0;
      final y = yy - ((time * .016 + i * .07) % 1) * .05;
      final p = CafePoint(-4.215, y, z), r = .003 + random.nextDouble() * .003;
      yield CafeFace(
        [
          p + CafePoint(0, -r * 1.9, 0),
          p + CafePoint(0, 0, r),
          p + CafePoint(0, r * 1.5, 0),
          p + CafePoint(0, 0, -r),
        ],
        const Color(0x7395b0b9),
        unlit: true,
        doubleSided: true,
      );
    }
  }
}
