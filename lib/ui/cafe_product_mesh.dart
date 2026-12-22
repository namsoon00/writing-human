import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_models.dart';
import '../cafe/cafe_space.dart';
import '../cafe/cafe_tea.dart';

typedef _ProjectedPoint = ({Offset point, double depth});

/// Project the same textured product meshes used by the room. Only the
/// notebook and the selected pen are drawn here, independently of editing.
void _paintModels(
  Canvas canvas,
  CafeModels assets,
  List<CafeModel> parts,
  _ProjectedPoint Function(CafePoint) project,
  double Function(CafePoint) light,
) {
  final texture = assets.texture;
  if (texture == null) return;
  final triangles =
      <
        ({
          double depth,
          List<Offset> points,
          List<Offset> uv,
          List<Color> colors,
        })
      >[];
  for (final part in parts) {
    final mesh = assets.meshes[part];
    if (mesh == null) continue;
    final vertices = mesh.positions.map(project).toList(growable: false);
    final uv = mesh.uv
        .map((p) => Offset(p.dx * texture.width, p.dy * texture.height))
        .toList(growable: false);
    final colors = mesh.normals
        .map((normal) {
          final shade = light(normal).clamp(.55, 1.0);
          final value = (shade * 255).round();
          return Color.fromARGB(255, value, value, value);
        })
        .toList(growable: false);
    for (var i = 0; i < mesh.indices.length; i += 3) {
      final a = mesh.indices[i],
          b = mesh.indices[i + 1],
          c = mesh.indices[i + 2];
      final points = [vertices[a], vertices[b], vertices[c]];
      triangles.add((
        depth: (points[0].depth + points[1].depth + points[2].depth) / 3,
        points: points.map((p) => p.point).toList(growable: false),
        uv: [uv[a], uv[b], uv[c]],
        colors: [colors[a], colors[b], colors[c]],
      ));
    }
  }
  triangles.sort((a, b) => a.depth.compareTo(b.depth));
  final vertices = ui.Vertices(
    ui.VertexMode.triangles,
    [for (final triangle in triangles) ...triangle.points],
    textureCoordinates: [for (final triangle in triangles) ...triangle.uv],
    colors: [for (final triangle in triangles) ...triangle.colors],
  );
  // CanvasKit shaders own their image handle; the room keeps the original.
  final shader = ui.ImageShader(
    kIsWeb ? texture.clone() : texture,
    ui.TileMode.clamp,
    ui.TileMode.clamp,
    Matrix4.identity().storage,
  );
  try {
    canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()
        ..shader = shader
        ..filterQuality = FilterQuality.medium,
    );
  } finally {
    vertices.dispose();
    shader.dispose();
  }
}

class CafeNotebookModelSurface extends StatefulWidget {
  const CafeNotebookModelSurface({
    super.key,
    required this.cover,
    required this.paper,
    required this.color,
    required this.closeUp,
    this.showRibbon = true,
  });
  final int cover, paper;
  final Color color;
  final bool closeUp, showRibbon;

  @override
  State<CafeNotebookModelSurface> createState() =>
      _CafeNotebookModelSurfaceState();
}

class _CafeNotebookModelSurfaceState extends State<CafeNotebookModelSurface> {
  late final Future<CafeModels> _models = CafeModels.load(
    includeAvatars: false,
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: widget.color,
    child: FutureBuilder<CafeModels>(
      future: _models,
      builder: (context, snapshot) {
        final models = snapshot.data;
        if (models == null) return const SizedBox.expand();
        return CustomPaint(
          key: const ValueKey('cafe-notebook-model-surface'),
          painter: _NotebookPainter(
            models,
            widget.cover,
            widget.paper,
            widget.closeUp,
            widget.color,
            widget.showRibbon,
          ),
          child: ClipPath(
            clipper: _NotebookPaperClipper(widget.closeUp),
            child: DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: const AssetImage('assets/images/cotton-paper.jpg'),
                  repeat: ImageRepeat.repeat,
                  scale: 2,
                  opacity: .22,
                  colorFilter: ColorFilter.mode(
                    widget.color,
                    BlendMode.modulate,
                  ),
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    ),
  );
}

RRect _notebookLeaf(Size size, bool closeUp, {required double edge}) {
  final extent = closeUp
      ? math.max(size.height, size.width * 1.72)
      : size.height;
  return RRect.fromRectAndCorners(
    Rect.fromLTRB(
      -16,
      3,
      math.max(0, size.width - edge),
      math.max(3, extent - edge),
    ),
    topRight: const Radius.circular(12),
    bottomRight: const Radius.circular(13),
  );
}

class _NotebookPaperClipper extends CustomClipper<Path> {
  const _NotebookPaperClipper(this.closeUp);
  final bool closeUp;
  @override
  Path getClip(Size size) =>
      Path()..addRRect(_notebookLeaf(size, closeUp, edge: 16));
  @override
  bool shouldReclip(_NotebookPaperClipper old) => closeUp != old.closeUp;
}

class _NotebookPainter extends CustomPainter {
  const _NotebookPainter(
    this.models,
    this.cover,
    this.paper,
    this.closeUp,
    this.color,
    this.showRibbon,
  );
  final CafeModels models;
  final int cover, paper;
  final bool closeUp, showRibbon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final coverModel = const [
      CafeModel.notebookCoverBrown,
      CafeModel.notebookCoverIvory,
      CafeModel.notebookCoverBlue,
    ][cover];
    final paperModel = const [
      CafeModel.notebookPaperCotton,
      CafeModel.notebookPaperWarm,
      CafeModel.notebookPaperGray,
      CafeModel.notebookPaperCream,
    ][paper];
    final ribbon = const [
      CafeModel.notebookRibbonBrown,
      CafeModel.notebookRibbonIvory,
      CafeModel.notebookRibbonBlue,
    ][cover];
    final gutter = size.width < 350 ? 9.0 : 12.0;
    final across = (size.width - gutter - 3) * 2;
    // An almost overhead view keeps the type editable and the binding visible.
    // When the keyboard is raised, the viewport crops the book at its foot.
    final extent = closeUp
        ? math.max(size.height, size.width * 1.72)
        : size.height;
    final depth = math.max(1.0, extent - 11);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // A close camera exposes the cover and the paper block's small thickness.
    // The anti-aliased edges refine the low-poly silhouette at this scale.
    final coverOutline = RRect.fromRectAndCorners(
      Rect.fromLTRB(-size.width, 2, size.width - 2, extent - 2),
      topRight: const Radius.circular(15),
      bottomRight: const Radius.circular(15),
    );
    canvas.drawRRect(
      coverOutline,
      Paint()
        ..color = const [
          Color(0xff484b34),
          Color(0xffcbbda6),
          Color(0xff4a5669),
        ][cover],
    );
    canvas.save();
    canvas.clipRRect(coverOutline);
    _ProjectedPoint project(CafePoint p) => (
      point: Offset(
        gutter + p.x * across - p.y * 2,
        6 + (p.z + .5) * depth - p.y * 9,
      ),
      depth: p.y + p.z * .08,
    );
    double light(CafePoint n) => .89 + .10 * n.y.abs() + .02 * n.x;
    _paintModels(canvas, models, [coverModel], project, light);
    _paintModels(canvas, models, [paperModel], project, light);
    if (showRibbon) _paintModels(canvas, models, [ribbon], project, light);
    canvas.restore();
    // The imported model is designed for room-distance viewing. At notebook
    // distance, add the corresponding cut edges and high-resolution paper face.
    final layers = showRibbon ? 7 : 10;
    for (var i = 0; i < layers; i++) {
      final sheet = _notebookLeaf(
        size,
        closeUp,
        edge: 6 + i * (showRibbon ? 1.35 : .9),
      );
      canvas.drawRRect(
        sheet,
        Paint()
          ..color = Color.lerp(
            color,
            const Color(0xff827768),
            .10 + (i.isEven ? .045 : 0),
          )!,
      );
      canvas.drawRRect(
        sheet,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .55
          ..color = const Color(0x4d938776),
      );
    }
    final leaf = _notebookLeaf(size, closeUp, edge: 16);
    canvas.drawRRect(leaf, Paint()..color = color);
    canvas.save();
    canvas.clipRRect(leaf);
    final rect = Rect.fromLTWH(0, 0, size.width, extent);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x22584939),
            Color(0x0b766857),
            Colors.transparent,
            Color(0x083b322b),
          ],
          stops: [0, .035, .095, 1],
        ).createShader(rect),
    );
    final gutterShade = Rect.fromLTWH(0, 3, 19, extent - 19);
    canvas.drawRect(
      gutterShade,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x00ffffff),
            Color(0x24554a3b),
            Color(0x15ffffff),
            Colors.transparent,
          ],
          stops: [0, .43, .65, 1],
        ).createShader(gutterShade),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NotebookPainter old) =>
      models != old.models ||
      cover != old.cover ||
      paper != old.paper ||
      closeUp != old.closeUp ||
      showRibbon != old.showRibbon ||
      color != old.color;
}

/// The selected loose tea rests in the same modeled ceramic dish as the desk.
class CafeTeaLeafPreview extends StatefulWidget {
  const CafeTeaLeafPreview({
    super.key,
    required this.tea,
    required this.teaSetIndex,
  });
  final CafeTea tea;
  final int teaSetIndex;

  @override
  State<CafeTeaLeafPreview> createState() => _CafeTeaLeafPreviewState();
}

class _CafeTeaLeafPreviewState extends State<CafeTeaLeafPreview> {
  late final Future<CafeModels> _models = CafeModels.load(
    includeAvatars: false,
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 112,
    height: 82,
    child: FutureBuilder<CafeModels>(
      future: _models,
      builder: (context, snapshot) => CustomPaint(
        painter: _TeaLeafPreviewPainter(
          snapshot.data,
          widget.tea,
          widget.teaSetIndex,
        ),
      ),
    ),
  );
}

class _TeaLeafPreviewPainter extends CustomPainter {
  const _TeaLeafPreviewPainter(this.models, this.tea, this.setIndex);
  final CafeModels? models;
  final CafeTea tea;
  final int setIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 3);
    final plate = Rect.fromCenter(center: center, width: 91, height: 59);
    canvas.drawOval(
      plate.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x244c3a2c)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    final available = models;
    if (available == null) {
      canvas.drawOval(plate, Paint()..color = const Color(0xffcfc4ad));
    } else {
      final kind = const [
        CafeModel.leafDish,
        CafeModel.leafDishCeladon,
        CafeModel.leafDishChestnut,
      ][setIndex.clamp(0, 2)];
      _paintModels(
        canvas,
        available,
        [kind],
        (p) => (
          point: center + Offset(p.x * 91, p.z * 58 - p.y * 9),
          depth: p.y + p.z * .5,
        ),
        (n) => .82 + .17 * n.y.abs(),
      );
    }
    for (var i = 0; i < 76; i++) {
      final angle = i * 2.399963;
      final radius = math.sqrt((i + 1) / 76) * 25;
      final origin =
          center +
          Offset(math.cos(angle) * radius, math.sin(angle) * radius * .58 - 3);
      final length = switch (tea.family) {
        CafeTeaFamily.roasted => 7.0 + i % 5,
        CafeTeaFamily.herbal => 3.5 + i % 4,
        CafeTeaFamily.oolong when tea == CafeTea.dongDing => 3.0,
        _ => 5.0 + i % 4,
      };
      final leafWidth = switch (tea.family) {
        CafeTeaFamily.roasted || CafeTeaFamily.herbal => 1.25,
        CafeTeaFamily.white => 2.8,
        _ => 1.8,
      };
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(i * 1.17 + math.sin(i * 5.17) * .7);
      final leaf = Path()
        ..moveTo(-length / 2, 0)
        ..quadraticBezierTo(0, -leafWidth * 1.2, length / 2, -.5)
        ..quadraticBezierTo(0, leafWidth, -length / 2, 0);
      final color = Color.lerp(
        tea.dryColor,
        const Color(0xffc5aa7c),
        (i % 5) * .065,
      )!;
      canvas.drawPath(leaf, Paint()..color = color);
      canvas.drawLine(
        Offset(-length * .36, 0),
        Offset(length * .35, -.3),
        Paint()
          ..color = color.withValues(alpha: .72)
          ..strokeWidth = .6,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TeaLeafPreviewPainter oldDelegate) =>
      oldDelegate.models != models ||
      oldDelegate.tea != tea ||
      oldDelegate.setIndex != setIndex;
}

/// Rasterize just the front of the selected physical pen once. The contact
/// point is fixed at (10, 10), so stroke animation never moves the glyph.
Future<ui.Image> renderCafePenTip(CafeDeskPen pen) async {
  final assets = await CafeModels.load(includeAvatars: false);
  final model = switch (pen) {
    CafeDeskPen.fountain => CafeModel.fountainPen,
    CafeDeskPen.ballpoint => CafeModel.hexPen,
    CafeDeskPen.pencil => CafeModel.pencil,
    CafeDeskPen.smooth => CafeModel.smoothPen,
    CafeDeskPen.gel => CafeModel.gelPen,
    CafeDeskPen.light => CafeModel.lightPen,
  };
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const bounds = Rect.fromLTWH(0, 0, 128, 96);
  canvas.saveLayer(bounds, Paint());
  const direction = Offset(.82, .572);
  const width = Offset(-.572, .82);
  const point = Offset(10, 10);
  _paintModels(canvas, assets, [model], (p) {
    return (
      point:
          point +
          direction * (p.y * 235) +
          width * (p.x * 18) +
          const Offset(2.5, -3) * p.z,
      depth: p.z,
    );
  }, (n) => .81 + .17 * n.z.abs() + .05 * n.x);
  canvas.drawRect(
    bounds,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = ui.Gradient.linear(
        const Offset(62, 44),
        const Offset(122, 86),
        [Colors.white, Colors.transparent],
      ),
  );
  canvas.restore();
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(128, 96);
  } finally {
    picture.dispose();
  }
}
