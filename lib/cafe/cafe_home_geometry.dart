part of 'cafe_world.dart';

extension CafeHomeGeometry on CafeWorld {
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
        final modelHeight = close ? .365 : .435;
        if (_model(
          CafeModel.deskLamp,
          CafePoint(x, .753, z),
          CafePoint(.157, modelHeight, .157),
          tint: const [
            Color(0xffffffff),
            Color(0xffaaa4a4),
            Color(0xffb8c9b7),
          ][space.finish(id)],
        )) {
          final lamp = CafePoint(x, .753 + modelHeight * .81, z);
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
          pendantGains.add(gain * (close ? .42 : .48));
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
