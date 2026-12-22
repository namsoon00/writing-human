import 'dart:math' as math;
import 'dart:ui';

import 'cafe_camera.dart';
import 'cafe_tea.dart';

typedef CafeTeaLeafFacet = ({List<CafePoint> points, Color color});

/// The same inexpensive folded leaves are used in the tray, falling into the
/// pot and on the tea tasting plate. Local dimensions are relative to a leaf.
List<CafeTeaLeafFacet> cafeTeaLeafFacets(
  CafeTea tea,
  int index, {
  bool wet = false,
}) {
  final rice = tea == CafeTea.genmaicha && index % 3 == 0;
  final rolled =
      !wet && (tea == CafeTea.dongDing || tea == CafeTea.puer && index.isEven);
  final (length, width, rise, curl) = wet && !rice
      ? switch (tea) {
          CafeTea.rooibos => (.65, .08, .07, .06),
          CafeTea.hojicha => (1.35, .18, .08, .10),
          _ => (1.65, .62, .12, .13),
        }
      : switch (tea) {
          CafeTea.saejak => (1.10, .15, .11, .19),
          CafeTea.sencha => (1.26, .09, .065, .07),
          CafeTea.green => (1.10, .25, .13, .15),
          CafeTea.hojicha => (1.27, .10, .10, .09),
          CafeTea.genmaicha when rice => (.40, .29, .18, .0),
          CafeTea.genmaicha => (1.02, .14, .09, .14),
          CafeTea.whitePeony => (1.23, .49, .15, .10),
          CafeTea.baozhong => (1.27, .29, .19, .21),
          CafeTea.dongDing => (.48, .39, .28, .0),
          CafeTea.black => (1.04, .19, .17, .23),
          CafeTea.darjeeling => (.95, .31, .13, .16),
          CafeTea.puer => (.77, .38, .20, .16),
          CafeTea.rooibos => (.52, .06, .055, .05),
        };
  final scale = .84 + (index % 5) * .075;
  final l = length * scale, b = width * scale, h = rise * scale;
  final base = rice
      ? const Color(0xffb88d4c)
      : wet
      ? Color.lerp(tea.dryColor, tea.color, .24)!
      : tea.dryColor;
  Color shade(double t) => Color.lerp(base, const Color(0xffdad0a0), t)!;
  final light = shade(.15 + (index % 4) * .035);
  final dark = Color.lerp(base, const Color(0xff292619), .24)!;
  if (rice || rolled) {
    final top = CafePoint(0, h, 0);
    final ring = [
      for (var i = 0; i < 6; i++)
        CafePoint(
          math.cos(i * math.pi / 3) * l / 2,
          h * .32,
          math.sin(i * math.pi / 3) * b / 2,
        ),
    ];
    return [
      for (var i = 0; i < ring.length; i++)
        (
          points: [top, ring[(i + 1) % ring.length], ring[i]],
          color: i.isEven ? light : base,
        ),
    ];
  }
  final bend = curl * (index.isEven ? 1 : -1);
  final head = CafePoint(-l / 2, h * .16, 0);
  final neck = CafePoint(-l * .14, h * .7, bend * .3);
  final ridge = CafePoint(l * .17, h, bend);
  final tip = CafePoint(l / 2, h * .38, bend * .4);
  final left = CafePoint(-l * .10, 0, bend * .3 + b / 2);
  final right = CafePoint(-l * .10, h * .07, bend * .3 - b / 2);
  final outerLeft = CafePoint(l * .24, h * .17, bend + b * .36);
  final outerRight = CafePoint(l * .24, 0, bend - b * .36);
  return [
    (points: [head, left, neck], color: base),
    (points: [head, neck, right], color: light),
    (points: [neck, left, outerLeft, ridge], color: dark),
    (points: [neck, ridge, outerRight, right], color: light),
    (points: [ridge, outerLeft, tip], color: base),
    (points: [ridge, tip, outerRight], color: base),
  ];
}
