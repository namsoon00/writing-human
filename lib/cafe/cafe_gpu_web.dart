import 'dart:async';
import 'dart:math' as math;
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:web/web.dart' as web;
import 'cafe_renderer.dart';
import 'cafe_world.dart';

@JS('globalThis.writingCafeGpuCreate')
external JSFunction? get _factory;
@JS('globalThis.writingCafeGpuCreate')
external _Gpu? _create(web.HTMLCanvasElement canvas);
extension type _Gpu(JSObject _) implements JSObject {
  external void texture(
    JSString id,
    JSNumber w,
    JSNumber h,
    JSUint8Array bytes,
    JSBoolean clamp,
    JSBoolean printedInk,
  );
  external void clear();
  external void keepTextures(JSAny? ids);
  external void batch(
    JSString key,
    JSFloat32Array data,
    JSNumber room,
    JSBoolean alpha,
    JSBoolean cutout,
    JSAny? detail,
  );
  external void begin();
  external void dynamic(
    JSString key,
    JSFloat32Array data,
    JSNumber room,
    JSBoolean alpha,
    JSBoolean cutout,
  );
  external void draw(
    JSFloat32Array camera,
    JSNumber width,
    JSNumber height,
    JSNumber ratio,
    JSAny? rooms,
    JSNumber omit,
    JSNumber buildMs,
    JSNumber visibleRooms,
    JSBoolean economy,
    JSNumber omitSecondary,
  );
  external void dispose();
}

Widget cafeSurface(CafeRenderer painter) => _factory == null
    ? CustomPaint(painter: painter, size: Size.infinite)
    : _Surface(painter: painter);

class _Surface extends StatefulWidget {
  const _Surface({required this.painter});
  final CafeRenderer painter;
  @override
  State<_Surface> createState() => _SurfaceState();
}

class _SurfaceState extends State<_Surface> {
  _Gpu? gpu;
  CafeGpuGeometry? geometry;
  CafeWorld? world;
  (int, int)? staticRevision;
  List<ui.Image?> textures = [];
  final _batchData = Expando<JSFloat32Array>();
  final uploaded = <ui.Image>{};
  bool failed = false, busy = false, ready = false;
  Size size = Size.zero;
  List<ui.Image?> imageList(CafeRenderer p) => [
    p.wood,
    p.walnut,
    p.limestone,
    p.woven,
    p.knit,
    p.plaster,
    p.artwork,
    p.gravel,
    p.earth,
    p.fieldstone,
    p.tree,
    p.flowers,
    p.blossom,
    p.lawn,
    p.sign,
    ...p.framedArt,
    p.letterAtlas,
    p.world.models.texture,
    for (final avatar in p.world.models.avatars) avatar.texture,
  ];
  @override
  void didUpdateWidget(_Surface old) {
    super.didUpdateWidget(old);
    if (widget.painter.shouldRepaint(old.painter) ||
        !listEquals(widget.painter.framedArt, old.painter.framedArt)) {
      sync();
    }
  }

  Future<void> sync() async {
    if (!mounted || gpu == null || failed || size.isEmpty || busy) return;
    final p = widget.painter, images = imageList(p);
    final anchor = world != null && world!.linkedWorld == p.world
        ? world!
        : p.world;
    final revision = (anchor.faces.revision, anchor.linkedWorld.faces.revision);
    bool latest() {
      final current = widget.painter;
      return (current.world == p.world ||
              current.world == p.world.linkedWorld) &&
          anchor.faces.revision == revision.$1 &&
          anchor.linkedWorld.faces.revision == revision.$2 &&
          listEquals(imageList(current), images);
    }

    if (world != anchor ||
        staticRevision != revision ||
        !listEquals(images, textures)) {
      busy = true;
      final g = CafeGpuGeometry(p);
      final pending = images.whereType<ui.Image>().toSet();
      try {
        for (final source in pending) {
          if (uploaded.contains(source)) continue;
          final clone = source.clone();
          try {
            final data = await clone.toByteData(
              format: ui.ImageByteFormat.rawStraightRgba,
            );
            if (!mounted || gpu == null || failed) return;
            if (data != null) {
              gpu!.texture(
                g.imageId(source).toJS,
                clone.width.toJS,
                clone.height.toJS,
                data.buffer.asUint8List().toJS,
                [
                  p.sign,
                  p.artwork,
                  p.tree,
                  p.flowers,
                  p.blossom,
                  p.letterAtlas,
                  p.world.models.texture,
                  for (final avatar in p.world.models.avatars) avatar.texture,
                  ...p.framedArt,
                ].contains(source).toJS,
                identical(source, p.letterAtlas).toJS,
              );
              uploaded.add(source);
            }
          } finally {
            clone.dispose();
          }
          // A new atlas or loaded materials can supersede this request while
          // reading texture bytes. Batch the newest room only.
          if (!latest()) break;
        }
        if (latest()) {
          final fixed = g.staticBatches();
          gpu!.clear();
          for (final b in fixed) {
            gpu!.batch(
              b.key.toJS,
              b.data.toJS,
              b.room.toJS,
              b.alpha.toJS,
              b.cutout.toJS,
              b.detailRange > 0 ? b.detailBounds.jsify() : null,
            );
          }
          gpu!.keepTextures(pending.map(g.imageId).toList().jsify());
          uploaded.retainAll(pending);
          world = p.world;
          staticRevision = (
            p.world.faces.revision,
            p.world.linkedWorld.faces.revision,
          );
          textures = images;
          geometry = g;
          if (!ready) setState(() => ready = true);
        }
      } catch (_) {
        if (mounted) setState(() => failed = true);
      } finally {
        busy = false;
      }
      if (!mounted || failed) return;
      if (!latest()) {
        unawaited(sync());
        return;
      }
    }
    draw();
  }

  void draw() {
    if (!ready || gpu == null || geometry == null || !mounted || failed) return;
    final watch = Stopwatch()..start();
    final p = widget.painter, g = geometry!, camera = g.cameraFor(p);
    final rooms = g.visibleRooms(p, size);
    gpu!.begin();
    for (final b in g.moving(p, visibleRooms: rooms)) {
      gpu!.dynamic(
        b.key.toJS,
        _batchData[b] ??= b.data.toJS,
        b.room.toJS,
        b.alpha.toJS,
        b.cutout.toJS,
      );
    }
    final f = CafeRenderer.focalLength(size) * camera.lens;
    final c = <double>[
      camera.position.x,
      camera.position.y,
      camera.position.z,
      camera.right.x,
      camera.right.y,
      camera.right.z,
      camera.up.x,
      camera.up.y,
      camera.up.z,
      camera.forward.x,
      camera.forward.y,
      camera.forward.z,
      2 * f / size.width,
      2 * f / size.height,
    ];
    gpu!.draw(
      Float32List.fromList(c).toJS,
      size.width.toJS,
      size.height.toJS,
      (p.reducedDetail
              ? math.min(
                  MediaQuery.devicePixelRatioOf(context),
                  p.economy ? .9 : 1.15,
                )
              : p.economy
              ? math.min(MediaQuery.devicePixelRatioOf(context), 1.15)
              : MediaQuery.devicePixelRatioOf(context))
          .toJS,
      g.rooms(p).jsify(),
      g.id(p.use?.id).toJS,
      (watch.elapsedMicroseconds / 1000).toJS,
      rooms.toJS,
      p.economy.toJS,
      g.id(p.use?.secondaryObjectId).toJS,
    );
    p.onPresented?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return CustomPaint(painter: widget.painter, size: Size.infinite);
    }
    return LayoutBuilder(
      builder: (context, box) {
        if (size != box.biggest) {
          size = box.biggest;
          WidgetsBinding.instance.addPostFrameCallback((_) => sync());
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            HtmlElementView.fromTagName(
              tagName: 'canvas',
              // This view only draws; Flutter owns walking and orbit gestures.
              hitTestBehavior: PlatformViewHitTestBehavior.transparent,
              onElementCreated: (element) {
                final canvas = element as web.HTMLCanvasElement;
                canvas.style
                  ..width = '100%'
                  ..height = '100%'
                  ..pointerEvents = 'none'
                  ..backgroundColor = '#ece4d4';
                canvas.addEventListener(
                  'webglcontextlost',
                  ((web.Event e) {
                    if (mounted) setState(() => failed = true);
                  }).toJS,
                );
                gpu = _create(canvas);
                if (gpu == null) {
                  if (mounted) setState(() => failed = true);
                  return;
                }
                sync();
              },
            ),
            if (!ready)
              ColoredBox(
                color: const Color(0xffece4d4),
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: const Text('카페 여는 중'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    gpu?.dispose();
    gpu = null;
    super.dispose();
  }
}
