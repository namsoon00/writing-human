import 'dart:ui' as ui;
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_home.dart';
import '../cafe/cafe_atmosphere.dart';
import '../cafe/cafe_materials.dart';
import '../cafe/cafe_watercolor.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_gpu_stub.dart'
    if (dart.library.js_interop) '../cafe/cafe_gpu_web.dart'
    as gpu;
import '../cafe/cafe_view_controller.dart';
import '../cafe/cafe_visit.dart';
import '../cafe/cafe_world.dart';
import '../cafe/cafe_walk.dart';
import '../cafe/cafe_body.dart';
import 'cafe_desk_edge.dart';
import 'paper.dart';

/// A room seen at eye level from a desk and from behind the avatar on foot.
class CafeScene extends StatefulWidget {
  const CafeScene({
    super.key,
    required this.controller,
    this.interactive = true,
    this.onSeatSelected,
    this.onTargetSelected,
    this.onWrite,
    this.editing = false,
    this.placingId,
    this.onObjectSelected,
    this.onObjectPlaced,
    this.onItemActivated,
    this.onWalk,
    this.onPutDown,
    this.moment,
    this.clock = DateTime.now,
    this.deskSource,
    this.deskWriting = '',
    this.deskAction,
    this.showWritingMarker = true,
    this.onRenderTiming,
    this.cacheGeometry = true,
    this.detailCulling = true,
    this.hardwareRendering = true,
  });
  final void Function(CafeRenderTiming)? onRenderTiming;
  final bool cacheGeometry;
  final bool detailCulling;
  final bool hardwareRendering;
  final DateTime? moment;
  final DateTime Function() clock;
  final ({String title, String text, String citation})? deskSource;
  final String deskWriting;
  final Widget? deskAction;
  final bool showWritingMarker;
  final CafeViewController controller;
  final bool interactive;
  final bool editing;
  final String? placingId;
  final ValueChanged<String>? onObjectSelected;
  final ValueChanged<CafePoint>? onObjectPlaced;
  final bool Function(String)? onItemActivated;
  final ValueChanged<CafePoint>? onWalk;
  final VoidCallback? onPutDown;
  final ValueChanged<CafeSeat>? onSeatSelected;
  final ValueChanged<CafeTarget>? onTargetSelected;
  final VoidCallback? onWrite;
  @override
  State<CafeScene> createState() => _CafeSceneState();
}

class _CafeSceneState extends State<CafeScene>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool get _reducedDetail =>
      widget.controller.reducedDetail || cafeReducedDetail;
  final focus = FocusNode(debugLabel: '카페 둘러보기');
  late final AnimationController travel;
  late final AnimationController useAnimation;
  int useRequest = 0;
  double lastTravelTime = 0;
  CafeWalkTiming? timing;
  late final Ticker calm;
  late final Ticker keyboard;
  late final AnimationController _deskEdge;
  bool _deskWelcomeShown = false;
  bool _deskWelcomeQueued = false;
  bool _welcoming = false;
  List<String> _litDeskItems = const [];
  (CafeCamera, CafeWorld, Size)? _edgeKey;
  final _edgeShapes = <String, ui.Path>{};
  late final AnimationController gaitRecovery;
  int settledRequest = 0;
  final heldKeys = <LogicalKeyboardKey>{};
  double keySpeed = 0, keyElapsed = 0;
  void _stopKeys() {
    heldKeys.clear();
    keyboard.stop();
    keySpeed = 0;
    keyElapsed = 0;
    if (widget.controller.walkSpeed > 0 && !widget.controller.travelling) {
      widget.controller.stopWalking(smooth: true);
    }
  }

  void _focusChanged() {
    if (!focus.hasFocus) _stopKeys();
  }

  void _keyFrame(Duration elapsed) {
    if (!widget.interactive ||
        widget.editing ||
        !appActive ||
        heldKeys.isEmpty ||
        widget.controller.using ||
        widget.controller.heldId != null) {
      _stopKeys();
      return;
    }
    final now = elapsed.inMicroseconds / 1000000,
        dt = (now - keyElapsed).clamp(.001, .04);
    keyElapsed = now;
    keySpeed = math.min(CafeBody.walkSpeed, keySpeed + dt * .95);
    bool held(LogicalKeyboardKey a, [LogicalKeyboardKey? b]) =>
        heldKeys.contains(a) || (b != null && heldKeys.contains(b));
    final side =
        (held(LogicalKeyboardKey.keyD) ? 1.0 : 0.0) -
        (held(LogicalKeyboardKey.keyA) ? 1.0 : 0.0);
    final ahead =
        (held(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp)
            ? 1.0
            : 0.0) -
        (held(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown)
            ? 1.0
            : 0.0);
    final length = math.sqrt(side * side + ahead * ahead);
    if (length > 0) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        sceneTime += dt;
        heldTime = sceneTime;
        widget.controller.effectTime = sceneTime;
      }
      widget.controller.freeStep(
        side / length * keySpeed * dt,
        ahead / length * keySpeed * dt,
        dt,
        animate: !MediaQuery.disableAnimationsOf(context),
      );
    } else {
      widget.controller.stopWalking(smooth: true);
    }
  }

  double sceneTime = 0, heldTime = 0;
  Timer? wallClock;
  late DateTime localTime = widget.clock();
  bool appActive = true;
  bool looking = false;
  Object? markerKey;
  CafeTarget? markerTarget;
  Offset? markerPoint;
  void _looking(bool value) {
    if (looking == value) return;
    setState(() => looking = value);
    _syncCalm();
  }

  bool calmReady = true;
  Timer? calmResume;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCalm();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    appActive = state == AppLifecycleState.resumed;
    if (appActive && mounted) setState(() => localTime = widget.clock());
    _syncCalm();
    if (!appActive) {
      _stopKeys();
      travel.stop();
      useAnimation.stop();
      widget.controller.cancelUse();
      widget.controller.look(0, 0);
      gaitRecovery.stop();
      widget.controller.advanceSettle(1);
    }
  }

  void _syncCalm() {
    final observeClock =
        mounted &&
        appActive &&
        TickerMode.valuesOf(context).enabled &&
        widget.moment == null;
    if (observeClock && wallClock == null) {
      localTime = widget.clock();
      wallClock = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() => localTime = widget.clock());
      });
    } else if (!observeClock) {
      wallClock?.cancel();
      wallClock = null;
    }
    final visible =
        mounted &&
        appActive &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    final animate =
        visible &&
        !looking &&
        !widget.controller.travelling &&
        !widget.controller.using &&
        heldKeys.isEmpty &&
        ((widget.controller.world.weather != CafeWeather.clear &&
                widget.controller.space.atmosphere.weatherMotion) ||
            (widget.controller.inCourtyard &&
                ((widget.controller.camera.position -
                                const CafePoint(-1.25, 1.62, 1))
                            .length <
                        7 ||
                    widget.controller.space.home.mood == 2)) ||
            (!widget.controller.inCourtyard &&
                widget.controller.camera.forward.x < -.5));
    if (animate && !calm.isActive) {
      calm.start();
    }
    if (!animate && calm.isActive) {
      calmResume?.cancel();
      calmReady = true;
      calm.stop();
      heldTime = sceneTime;
    }
  }

  List<CafeCamera> route = [];
  List<double> lengths = [];
  double total = 0;
  int request = 0;
  List<ui.Image?> framedArt = [];
  ui.Image? letterAtlas;
  ({int day, String? pinned, String? source, String? title, String writing})?
  atlasKey;
  int atlasGeneration = 0;
  late final defaultMoment = DateTime.now();
  ui.Image? wood,
      sign,
      walnut,
      limestone,
      woven,
      knit,
      plaster,
      artwork,
      gravel,
      earth,
      fieldstone,
      tree,
      flowers,
      blossom,
      lawn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    focus.addListener(_focusChanged);
    _deskEdge = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _litDeskItems = const []);
        }
      });
    keyboard = createTicker(_keyFrame);
    gaitRecovery = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() => widget.controller.advanceSettle(gaitRecovery.value));
    calm = createTicker((elapsed) {
      final next = heldTime + elapsed.inMicroseconds / 1000000;
      // Leave input time AFTER a completed decorative paint. Measuring only
      // from frame start keeps slow renderers permanently busy with scenery.
      if (calmReady && next - sceneTime >= .1 && mounted) {
        calmReady = false;
        setState(() => sceneTime = next);
        widget.controller.effectTime = sceneTime;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !calm.isActive) return;
          final weather =
              widget.controller.world.weather != CafeWeather.clear &&
              widget.controller.space.atmosphere.weatherMotion;
          calmResume = Timer(
            Duration(milliseconds: weather ? (_reducedDetail ? 90 : 45) : 180),
            () => calmReady = true,
          );
        });
      }
    });
    travel = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..addListener(_travelFrame);
    useAnimation =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 650),
          )
          ..addListener(() {
            final kind = widget.controller.useFrame?.kind;
            final tea = kind == CafeUseKind.sip || kind == CafeUseKind.refill;
            widget.controller.advanceUse(
              tea
                  ? useAnimation.value
                  : Curves.easeInOutCubic.transform(useAnimation.value),
            );
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              widget.controller.finishUse();
            }
          });
    useRequest = widget.controller.useRequest;
    request = widget.controller.request;
    widget.controller.addListener(_changed);
    _loadMaterials();
    _refreshAtlas();
  }

  Future<void> _refreshAtlas() async {
    final home = widget.controller.space.home,
        date = widget.moment ?? defaultMoment;
    final source = widget.deskSource?.text;
    final key = (
      day: CafeEditorial.day(date),
      pinned: home.pinned,
      source: source,
      title: widget.deskSource?.title,
      writing: widget.deskWriting,
    );
    if (key == atlasKey) return;
    atlasKey = key;
    final generation = ++atlasGeneration;
    final sentence = CafeEditorial.daily(date);
    final recorder = ui.PictureRecorder();
    // All copies of a card share one small atlas. No manuscript is uploaded.
    final drawing = Canvas(recorder);
    drawing.drawColor(const Color(0xfff5ecd8), BlendMode.src);
    drawing.scale(1, .75);
    final titles = ['오늘의 문장', '쓰는 인간의 쪽지', '내가 남긴 문장'];
    final bodies = [
      sentence.text,
      '잠시 쉬어 가도 좋아요.\n이번 주의 쪽지를 펼쳐 보세요.',
      home.pinned ?? '마음에 남은 한 줄을\n이곳에 놓아두세요.',
    ];
    for (var row = 0; row < 3; row++) {
      final y = row * 512.0;
      if (row == 0 && source != null) {
        drawing.drawRect(
          const Rect.fromLTWH(0, 0, 768, 512),
          Paint()..color = const Color(0xfff7e8c9),
        );
        drawing.drawRect(
          const Rect.fromLTWH(23, 22, 722, 461),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = const Color(0xffa98e69),
        );
        drawing.drawRect(
          const Rect.fromLTWH(54, 112, 660, 3),
          Paint()..color = const Color(0xffae7856),
        );
        _paintAtlasText(
          drawing,
          widget.deskSource!.title,
          const Offset(54, 46),
          width: 660,
          size: 46,
          lines: 1,
          color: brandInk,
        );
        _paintAtlasText(
          drawing,
          source.trim().replaceAll(RegExp(r'\s+'), ' '),
          const Offset(54, 148),
          width: 660,
          size: 62,
          lines: 3,
          color: const Color(0xff2a1e15),
        );
        continue;
      }
      drawing.drawRect(
        Rect.fromLTWH(row == 2 ? 196 : 30, y + 30, row == 2 ? 376 : 708, 452),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xffc7b596),
      );
      void text(
        String value,
        double top,
        double size,
        Color color, {
        int lines = 4,
      }) {
        final painter =
            TextPainter(
              text: TextSpan(
                text: value,
                style: TextStyle(
                  fontFamily: appFontFamily,
                  fontFamilyFallback: appFontFallback,
                  fontSize: size,
                  height: 1.7,
                  color: color,
                ),
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              maxLines: lines,
              ellipsis: '…',
            )..layout(
              minWidth: row == 2 ? 330 : 650,
              maxWidth: row == 2 ? 330 : 650,
            );
        painter.paint(drawing, Offset(row == 2 ? 219 : 59, y + top));
        painter.dispose();
      }

      text(titles[row], 60, row == 2 ? 29 : 38, brandInk, lines: 1);
      text(bodies[row], 155, row == 2 ? 29 : 39, brandInk);
      text(
        row == 0
            ? sentence.citation
            : row == 1
            ? '아무것도 쓰지 않고 머물러도 좋아요.'
            : '나의 자리, 나의 문장',
        415,
        23,
        muted,
        lines: 1,
      );
    }
    const writingTop = 512.0 * (CafeWorld.letterRows - 1);
    drawing.drawRect(
      const Rect.fromLTWH(0, writingTop, 768, 512),
      Paint()..color = const Color(0xfffcf5e8),
    );
    for (var i = 1; i <= 5; i++) {
      final rule = writingTop + 29 + i * 89;
      drawing.drawLine(
        Offset(38, rule),
        Offset(730, rule),
        Paint()
          ..color = const Color(0xffdfd0b5)
          ..strokeWidth = 2,
      );
    }
    if (widget.deskWriting.isNotEmpty) {
      // This atlas row covers one narrow notebook leaf. Lay out real
      // character proportions in half the logical width of the landscape card.
      drawing.save();
      drawing.scale(2, 1);
      _paintAtlasText(
        drawing,
        widget.deskWriting.characters.take(220).join(),
        const Offset(21, writingTop + 29),
        width: 340,
        size: 47,
        lines: 5,
        lineHeight: 1.89,
        color: const Color(0xff2b2019),
      );
      drawing.restore();
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(768, CafeWorld.letterRows * 384);
    picture.dispose();
    if (!mounted || generation != atlasGeneration) {
      image.dispose();
      return;
    }
    final previous = letterAtlas;
    setState(() => letterAtlas = image);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous?.dispose();
    });
  }

  void _paintAtlasText(
    Canvas canvas,
    String value,
    Offset at, {
    required double width,
    required double size,
    required int lines,
    required Color color,
    double lineHeight = 1.50,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
          fontSize: size,
          fontWeight: FontWeight.w600,
          height: lineHeight,
          color: color,
        ),
      ),
      maxLines: lines,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    painter.paint(canvas, at);
    painter.dispose();
  }

  Future<ui.Image?> _texture(String name, {int width = 768}) async {
    try {
      final data = await rootBundle.load('assets/images/$name');
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: _reducedDetail ? math.min(width, 512) : width,
        allowUpscaling: !_reducedDetail,
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (error) {
      debugPrint('Cafe material unavailable: $error');
      return null;
    }
  }

  Future<ui.Image> _paintedWood({bool walnut = false}) async {
    final source = await _texture('cafe-watercolor-oak.webp', width: 768);
    if (source == null) return CafeWatercolor.wood(walnut: walnut);
    try {
      return await CafeWatercolor.timber(source, walnut: walnut);
    } finally {
      source.dispose();
    }
  }

  Future<ui.Image?> _makeSign() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(const Color(0xffe9dfc9), BlendMode.src);
    const titles = ['쓰는 인간', '쓰는 인간의 추천', '나의 책장', '펜과 노트', '고요한 뜰'];
    const captions = [
      '오늘도, 한 문장',
      '마음에 드는 책을 만나 보세요',
      '지금 펼칠 글과 책',
      '내 취향으로 쓰는 도구',
      '잠시 머물러도 좋아요',
    ];
    for (var row = 0; row < titles.length; row++) {
      final title = TextPainter(
        text: TextSpan(
          text: titles[row],
          style: TextStyle(
            fontFamily: appFontFamily,
            fontFamilyFallback: appFontFallback,
            fontSize: row == 0 ? 105 : 76,
            color: brandInk,
            letterSpacing: 4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      title.paint(canvas, Offset((768 - title.width) / 2, row * 336 + 65));
      final caption = TextPainter(
        text: TextSpan(
          text: captions[row],
          style: const TextStyle(
            fontFamily: appFontFamily,
            fontFamilyFallback: appFontFallback,
            fontSize: 31,
            color: muted,
            letterSpacing: 3,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      caption.paint(canvas, Offset((768 - caption.width) / 2, row * 336 + 218));
      title.dispose();
      caption.dispose();
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(768, 1680);
    picture.dispose();
    return image;
  }

  Future<void> _loadMaterials() async {
    final images = await Future.wait([
      _paintedWood(),
      _makeSign(),
      _paintedWood(walnut: true),
      CafeWatercolor.stone(),
      CafeWatercolor.linen(),
      CafeWatercolor.plaster(),
      CafeMaterials.artwork(),
      CafeWatercolor.gravel(),
      _texture(
        'cafe-watercolor-tree.webp',
        width: 768,
      ).then<ui.Image?>((image) async => image ?? await CafeWatercolor.tree()),
      _texture('cafe-watercolor-flowers.webp', width: 768).then<ui.Image?>(
        (image) async => image ?? await CafeWatercolor.flowers(),
      ),
      _texture('cafe-art-botanical.webp', width: 1024),
      _texture('cafe-art-pond.webp', width: 1024),
      _texture('cafe-art-book.webp', width: 1024),
      CafeWatercolor.blossom(),
      CafeWatercolor.lawn(),
      CafeMaterials.knit(),
      CafeWatercolor.earth(),
      CafeWatercolor.fieldstone(),
    ]);
    if (!mounted) {
      for (final image in images) {
        image?.dispose();
      }
      return;
    }
    setState(() {
      wood = images[0];
      sign = images[1];
      walnut = images[2];
      limestone = images[3];
      woven = images[4];
      plaster = images[5];
      artwork = images[6];
      gravel = images[7];
      tree = images[8];
      flowers = images[9];
      framedArt = images.skip(10).take(3).toList();
      blossom = images[13];
      lawn = images[14];
      knit = images[15];
      earth = images[16];
      fieldstone = images[17];
    });
  }

  @override
  void didUpdateWidget(CafeScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      travel.stop();
      useAnimation.stop();
      gaitRecovery.stop();
      _deskWelcomeShown = false;
      oldWidget.controller.cancelUse();
      settledRequest = widget.controller.settleRequest;
      useRequest = widget.controller.useRequest;
      request = widget.controller.request;
      widget.controller.addListener(_changed);
    }
    if (oldWidget.controller != widget.controller || !widget.interactive) {
      _deskEdge.stop();
      _litDeskItems = const [];
    }
    if (oldWidget.deskSource != widget.deskSource ||
        oldWidget.deskWriting != widget.deskWriting ||
        oldWidget.moment != widget.moment ||
        oldWidget.controller != widget.controller) {
      _refreshAtlas();
    }
    _syncCalm();
  }

  void _changed() {
    final c = widget.controller;
    _refreshAtlas();
    if (settledRequest != c.settleRequest) {
      settledRequest = c.settleRequest;
      if (MediaQuery.disableAnimationsOf(context)) {
        c.advanceSettle(1);
      } else if (c.settling) {
        gaitRecovery.forward(from: 0);
      }
    } else if (!c.settling && gaitRecovery.isAnimating) {
      gaitRecovery.stop();
    }
    if (useRequest != c.useRequest) {
      useRequest = c.useRequest;
      _stopKeys();
      if (MediaQuery.disableAnimationsOf(context)) {
        c.advanceUse(1);
        c.finishUse();
      } else {
        final frame = c.useFrame;
        final cup = c.world.objects[frame?.id]?.type == CafeItemType.cup;
        useAnimation.duration = Duration(
          milliseconds: switch (frame?.kind) {
            CafeUseKind.sip => 3100,
            CafeUseKind.refill => 4800,
            CafeUseKind.water => 3900,
            CafeUseKind.putDown => cup ? 2200 : 1700,
            CafeUseKind.pickUp => cup ? 1550 : 1300,
            CafeUseKind.open || CafeUseKind.close => 1250,
            CafeUseKind.write => 650,
            _ => 1150,
          },
        );
        useAnimation.forward(from: 0);
      }
    }
    if (!c.using && useAnimation.isAnimating) useAnimation.stop();
    if (request != c.request) {
      request = c.request;
      travel.stop();
      route = cafeWalkRoute([c.camera, ...c.journey], c.world);
      lastTravelTime = 0;
      if (c.destination != null) {
        if (MediaQuery.disableAnimationsOf(context)) {
          c.updateCamera(c.destination!);
          c.finishTravel();
        } else {
          lengths = [];
          total = 0;
          for (var i = 1; i < route.length; i++) {
            final physical = (route[i].position - route[i - 1].position).length;
            final length = physical > 1e-5 ? physical : .24;
            lengths.add(length);
            total += length;
          }
          timing = CafeWalkTiming(
            total,
            speed: c.strolling ? CafeBody.strollSpeed : CafeBody.walkSpeed,
          );
          travel.duration = Duration(
            milliseconds: (timing!.seconds * 1000).round(),
          );
          travel.forward(from: 0);
        }
      }
    }
    if (mounted) {
      setState(() {});
      _syncCalm();
    }
  }

  static const _deskItems = [
    ('desk.window.book', .029, Offset(33, 50)),
    ('ritual.window.today', .064, Offset(20, -39)),
    ('desk.window.sourceBook', .031, Offset(39, 26)),
    ('desk.window.pen', .012, Offset(14, -10)),
    ('desk.window.cup', .066, Offset(16, 5)),
    ('desk.window.vase', .052, Offset(-14, -8)),
    ('lamp.desk.window', .17, Offset(14, 9)),
  ];
  bool get _deskEdgeEnabled =>
      widget.interactive &&
      widget.controller.atWindowDesk &&
      !widget.editing &&
      !looking &&
      !MediaQuery.disableAnimationsOf(context);

  void _afterDeskPresented() {
    // This method can run during paint or an asynchronous WebGL upload.
    if (!mounted || _deskWelcomeShown || _deskWelcomeQueued) return;
    _deskWelcomeQueued = true;
    final controller = widget.controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _deskWelcomeQueued = false;
      if (!mounted ||
          widget.controller != controller ||
          !_deskEdgeEnabled ||
          _deskWelcomeShown) {
        return;
      }
      _deskWelcomeShown = true;
      _lightDeskEdges(const [
        'desk.window.book',
        'ritual.window.today',
      ], welcome: true);
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _lightDeskEdges(List<String> ids, {bool welcome = false}) {
    setState(() {
      _litDeskItems = ids;
      _welcoming = welcome;
    });
    _deskEdge.duration = Duration(milliseconds: welcome ? 1550 : 720);
    _deskEdge.forward(from: 0);
  }

  void _flashDeskItem(String id) {
    if (!_deskEdgeEnabled || !_deskItems.any((item) => item.$1 == id)) return;
    _deskWelcomeShown = true;
    if (_welcoming ||
        _litDeskItems.singleOrNull != id ||
        _deskEdge.value > .20) {
      _lightDeskEdges([id]);
    }
  }

  bool _activateDeskItem(String id) {
    _flashDeskItem(id);
    return widget.onItemActivated?.call(id) == true;
  }

  Widget _deskEdgeLayer(CafeCamera camera, Size size) {
    final controller = widget.controller;
    final world = controller.world;
    if (_edgeKey != (camera, world, size)) {
      _edgeKey = (camera, world, size);
      _edgeShapes.clear();
    }
    final use = controller.useFrame;
    final liftedItem = use != null && cafePropLift(use) > .025 ? use.id : null;
    final shapes = [
      for (final id in _litDeskItems)
        if (id != liftedItem)
          _edgeShapes.putIfAbsent(
            id,
            () => cafeDeskEdge(world, camera, size, id),
          ),
    ];
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          key: const ValueKey('cafe-desk-edge-light'),
          painter: CafeDeskEdgePainter(shapes, _deskEdge, welcome: _welcoming),
        ),
      ),
    );
  }

  (CafeCamera, CafeWorld, Size)? _deskMarkerKey;
  List<({String id, Offset point})> _deskMarkers = [];

  List<Widget> _deskItemMarkers(CafeCamera camera, Size size) {
    final world = widget.controller.world;
    if (_deskMarkerKey != (camera, world, size)) {
      _deskMarkerKey = (camera, world, size);
      _deskMarkers = [];
      for (final (id, height, offset) in _deskItems) {
        final obj = world.objects[id];
        if (obj == null) continue;
        final center = CafeRenderer.project(
          obj.pivot + CafePoint(0, height, 0),
          camera,
          size,
        );
        if (center == null) continue;
        final point = center + offset;
        if (point.dx < 15 ||
            point.dx > size.width - 15 ||
            point.dy < 112 ||
            point.dy > size.height - 72 ||
            _deskMarkers.any(
              (mark) => (mark.point - point).distanceSquared < 900,
            )) {
          continue;
        }
        if (CafeRenderer.pick(center, camera, size, world)?.objectId == id) {
          _deskMarkers.add((id: id, point: point));
        }
      }
    }
    return [
      for (final marker in _deskMarkers)
        Positioned(
          left: marker.point.dx - 15,
          top: marker.point.dy - 15,
          width: 30,
          height: 30,
          child: Semantics(
            label: world.objects[marker.id]!.label,
            button: true,
            child: GestureDetector(
              key: ValueKey('cafe-desk-item-${marker.id}'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _flashDeskItem(marker.id),
              onTap: () => _activateDeskItem(marker.id),
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xc9fff4df),
                    border: Border.all(color: const Color(0xb46d5138)),
                  ),
                  child: const SizedBox.square(dimension: 8),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  String? _nearbyDeskItem(Offset touch, CafeCamera camera, Size size) {
    final world = widget.controller.world;
    final candidates = <({String id, Offset point, double distance})>[];
    for (final (id, height, _) in _deskItems) {
      final item = world.objects[id];
      if (item == null) continue;
      final center = CafeRenderer.project(
        item.pivot + CafePoint(0, height, 0),
        camera,
        size,
      );
      if (center == null || !(Offset.zero & size).contains(center)) continue;
      final distance = (center - touch).distanceSquared;
      if (distance <= 24 * 24) {
        candidates.add((id: id, point: center, distance: distance));
      }
    }
    candidates.sort((a, b) => a.distance.compareTo(b.distance));
    for (final target in candidates) {
      // A larger touch area must still respect the desk's visible objects.
      if (CafeRenderer.pick(target.point, camera, size, world)?.objectId ==
          target.id) {
        return target.id;
      }
    }
    return null;
  }

  void _travelFrame() {
    if (route.length < 2 || lengths.isEmpty) return;
    final seconds = travel.value * (travel.duration!.inMicroseconds / 1000000);
    final dt = (seconds - lastTravelTime).clamp(.001, .2);
    lastTravelTime = seconds;
    if (!MediaQuery.disableAnimationsOf(context)) {
      sceneTime += dt;
      heldTime = sceneTime;
      widget.controller.effectTime = sceneTime;
    }
    var distance = timing!.at(travel.value);
    var segment = 0;
    while (segment < lengths.length - 1 && distance > lengths[segment]) {
      distance -= lengths[segment];
      segment++;
    }
    final posture =
        (route[segment].position.y - route[segment + 1].position.y).abs() > .01;
    final progress = (distance / lengths[segment]).clamp(0.0, 1.0);
    widget.controller.advanceCamera(
      CafeCamera.interpolate(
        route[segment],
        route[segment + 1],
        posture ? CafeBody.ease(progress) : progress,
      ),
      dt: dt,
      walking:
          (route[segment].position.y - 1.62).abs() < .01 &&
          (route[segment + 1].position.y - 1.62).abs() < .01 &&
          (route[segment].position - route[segment + 1].position).length > .001,
    );
    if (travel.isCompleted) {
      route = [];
      widget.controller.finishTravel();
    }
  }

  void _activate(CafeTarget target) {
    final c = widget.controller;
    c.effectTime = sceneTime;
    if (c.travelling || c.using) return;
    if (widget.onTargetSelected != null) {
      widget.onTargetSelected!(target);
    } else if (target.seat != null) {
      widget.onSeatSelected?.call(target.seat!);
    }
  }

  Widget _deskButton(Size size, CafeCamera camera, Widget child) {
    final desk = widget.controller.world.objects['desk.window.book']!;
    final across = CafePoint(math.cos(desk.yaw), 0, math.sin(desk.yaw));
    final depth = CafePoint(math.sin(desk.yaw), 0, -math.cos(desk.yaw));
    final center = desk.pivot + const CafePoint(0, .031, 0);
    final corners = [
      for (final side in [-.215, .215])
        for (final end in [-.15, .15])
          CafeRenderer.project(
            center + across * side + depth * end,
            camera,
            size,
          ),
    ].nonNulls;
    final safe = MediaQuery.paddingOf(context);
    final maxTop = math.max(8.0, size.height - safe.bottom - 64);
    final width = MediaQuery.textScalerOf(
      context,
    ).scale(67).clamp(120.0, 170.0);
    final maxLeft = math.max(8.0, size.width - safe.right - width - 12);
    final projected = CafeRenderer.project(center, camera, size);
    final edge =
        projected != null &&
            (Offset.zero & size).contains(projected) &&
            corners.isNotEmpty
        ? (
            corners.map((p) => p.dx).reduce(math.max),
            corners.map((p) => p.dy).reduce(math.max),
          )
        : (size.width - safe.right - 12, maxTop - 12);
    return Positioned(
      left: (edge.$1 - width).clamp(8.0, maxLeft),
      top: (edge.$2 + 12).clamp(math.min(110.0, maxTop), maxTop),
      width: width,
      child: child,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    calmResume?.cancel();
    calm.dispose();
    wallClock?.cancel();
    keyboard.dispose();
    focus.removeListener(_focusChanged);
    widget.controller.removeListener(_changed);
    atlasGeneration++;
    letterAtlas?.dispose();
    travel.dispose();
    gaitRecovery.dispose();
    _deskEdge.dispose();
    useAnimation.dispose();
    focus.dispose();
    wood?.dispose();
    sign?.dispose();
    walnut?.dispose();
    limestone?.dispose();
    woven?.dispose();
    knit?.dispose();
    plaster?.dispose();
    artwork?.dispose();
    gravel?.dispose();
    earth?.dispose();
    fieldstone?.dispose();
    tree?.dispose();
    flowers?.dispose();
    blossom?.dispose();
    lawn?.dispose();
    for (final image in framedArt) {
      image?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KeyboardListener(
    focusNode: focus,
    onKeyEvent: widget.interactive
        ? (event) {
            final key = event.logicalKey, c = widget.controller;
            final walkingKeys = {
              LogicalKeyboardKey.keyW,
              LogicalKeyboardKey.keyS,
              LogicalKeyboardKey.keyA,
              LogicalKeyboardKey.keyD,
              LogicalKeyboardKey.arrowUp,
              LogicalKeyboardKey.arrowDown,
            };
            if (walkingKeys.contains(key)) {
              if (widget.editing || c.using || c.heldId != null) return;
              if (event is KeyUpEvent) {
                heldKeys.remove(key);
                if (heldKeys.isEmpty) _stopKeys();
              } else if (event is KeyDownEvent &&
                  c.seat == null &&
                  !c.resting) {
                if (heldKeys.isEmpty) {
                  c.look(0, 0);
                  keyElapsed = 0;
                  keySpeed = 0;
                }
                heldKeys.add(key);
                if (!keyboard.isActive) keyboard.start();
              }
              _syncCalm();
              return;
            }
            if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
            if (key == LogicalKeyboardKey.arrowLeft) c.look(.10, 0);
            if (key == LogicalKeyboardKey.arrowRight) c.look(-.10, 0);
            if (key == LogicalKeyboardKey.escape && c.heldId != null) {
              widget.onPutDown?.call();
              return;
            }
            if (key == LogicalKeyboardKey.escape &&
                (c.seat != null || c.resting)) {
              c.stand();
            }
          }
        : null,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest, c = widget.controller;
        final camera = widget.editing && c.atWindowDesk
            ? c.camera
            : c.viewCamera;
        final firstPerson = c.firstPerson;
        final useCamera = firstPerson ? null : c.actorCamera;
        final markers = <Widget>[];
        if (widget.interactive &&
            !looking &&
            !widget.editing &&
            !c.travelling &&
            !c.using &&
            c.heldId == null &&
            (c.contextId == null ||
                (c.seat != null &&
                    c.world.objects[c.contextId]?.type ==
                        CafeItemType.chair)) &&
            !c.resting) {
          final nextMarkerKey = (
            camera,
            c.world,
            size,
            c.seat,
            widget.showWritingMarker,
          );
          if (markerKey != nextMarkerKey) {
            CafeTarget? nearest;
            Offset? nearestPoint;
            var best = double.infinity;
            for (final target in c.world.targets) {
              if (c.seat != null && target.seat != c.seat && !c.inCourtyard) {
                continue;
              }
              final writing = target.seat == c.seat && c.seat != null;
              if (writing && !widget.showWritingMarker) continue;
              final anchor = writing
                  ? c.world.targetDesk(c.seat!)
                  : c.world.targetAnchor(target);
              final point = CafeRenderer.project(anchor, camera, size);
              final distance = (anchor - c.camera.position).length;
              if (point == null ||
                  point.dx < 35 ||
                  point.dx > size.width - 35 ||
                  point.dy < 130 ||
                  point.dy > size.height - 56 ||
                  (!writing &&
                      (distance > 3.5 ||
                          (point.dx / size.width - .5).abs() > .32))) {
                continue;
              }
              if (CafeRenderer.pick(
                    point,
                    camera,
                    size,
                    c.world,
                    useCamera: useCamera,
                  )?.target !=
                  target) {
                continue;
              }
              final score = writing
                  ? -1.0
                  : (point.dx / size.width - .5).abs() * 3 + distance / 10;
              if (score < best) {
                best = score;
                nearest = target;
                nearestPoint = point;
              }
            }
            markerKey = nextMarkerKey;
            markerTarget = nearest;
            markerPoint = nearestPoint;
          }
          final nearest = markerTarget, nearestPoint = markerPoint;
          if (nearest != null && nearestPoint != null) {
            final target = nearest, point = nearestPoint;
            final writing = target.seat != null && c.seat == target.seat;
            final label = writing ? '노트 펼치기' : target.label;
            final width = math.min(152.0, size.width - 32);
            final body = CafeRenderer.project(
              CafePoint(c.camera.position.x, .95, c.camera.position.z),
              camera,
              size,
            );
            final markerX = body != null && (point.dx - body.dx).abs() < 75
                ? (body.dx + 112).clamp(
                    width / 2 + 8,
                    size.width - width / 2 - 8,
                  )
                : point.dx;
            markers.add(
              Positioned(
                left: (markerX - width / 2).clamp(8, size.width - width - 8),
                top: (point.dy + (writing ? 46 : 18)).clamp(
                  130.0,
                  size.height - 62,
                ),
                width: width,
                child: Center(
                  child: Tooltip(
                    message: writing ? '이 자리에서 쓰기' : target.action,
                    child: TextButton(
                      key: writing
                          ? const ValueKey('cafe-start-writing')
                          : ValueKey('cafe-object-${target.name}'),
                      onPressed: () => _activate(target),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xfffff6e8),
                        backgroundColor: const Color(0x993d3026),
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: const BorderSide(color: Color(0x66e9d7b5)),
                        ),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, height: 1.35),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: firstPerson
                  ? widget.deskSource == null
                        ? '앉은 자리. 끌어 둘러보고, 책상 위 물건을 눌러 이용해요.'
                        : '창가 책상. ${widget.deskSource!.title}. ${widget.deskSource!.text}'
                  : '3인칭 카페. 끌어 둘러보고, 바닥을 눌러 걷고, 책상과 서가를 눌러 이용해요.',
              child: GestureDetector(
                key: const ValueKey('cafe-third-person-view'),
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTapDown: widget.interactive
                    ? (_) => focus.requestFocus()
                    : null,
                onTapUp: widget.interactive
                    ? (details) {
                        _stopKeys();
                        if (c.using) return;
                        final hit = CafeRenderer.pick(
                          details.localPosition,
                          camera,
                          size,
                          c.world,
                          use: c.useFrame,
                          useCamera: useCamera,
                        );
                        if (widget.editing) {
                          final selected = c.world.objects[widget.placingId];
                          if (selected != null) {
                            final dir = CafeRenderer.ray(
                              details.localPosition,
                              camera,
                              size,
                            );
                            final frame = selected.kind == CafeObjectKind.frame;
                            final divisor = frame ? dir.z : dir.y;
                            if (divisor.abs() > .00001) {
                              final distance = frame
                                  ? (selected.pivot.z - camera.position.z) /
                                        divisor
                                  : ((selected.kind == CafeObjectKind.floor
                                                ? 0
                                                : selected.pivot.y) -
                                            camera.position.y) /
                                        divisor;
                              if (distance > .075 && distance < 15) {
                                widget.onObjectPlaced?.call(
                                  camera.position + dir * distance,
                                );
                              }
                            }
                          } else if (hit?.objectId != null) {
                            widget.onObjectSelected?.call(hit!.objectId!);
                          }
                          return;
                        }
                        if (hit?.objectId != null &&
                            _activateDeskItem(hit!.objectId!)) {
                          return;
                        }
                        if (c.atWindowDesk &&
                            hit?.objectId == 'desk.window.table') {
                          final id = _nearbyDeskItem(
                            details.localPosition,
                            camera,
                            size,
                          );
                          if (id != null) _activateDeskItem(id);
                          return;
                        }
                        if (hit?.target != null) {
                          _activate(hit!.target!);
                        } else if (hit?.floor == true) {
                          if (widget.onWalk != null) {
                            widget.onWalk!(hit!.position);
                          } else {
                            c.walkTo(hit!.position);
                          }
                        }
                      }
                    : null,
                onLongPressStart:
                    widget.interactive && !widget.editing && !c.travelling
                    ? (details) {
                        final hit = CafeRenderer.pick(
                          details.localPosition,
                          camera,
                          size,
                          c.world,
                          use: c.useFrame,
                          useCamera: useCamera,
                        );
                        if (hit?.objectId != null) {
                          widget.onObjectSelected?.call(hit!.objectId!);
                        }
                      }
                    : null,
                onPanStart: widget.interactive
                    ? (_) {
                        _looking(true);
                        if (c.travelling) c.look(0, 0);
                      }
                    : null,
                onPanEnd: widget.interactive ? (_) => _looking(false) : null,
                onPanCancel: widget.interactive ? () => _looking(false) : null,
                onPanUpdate: widget.interactive
                    ? (details) => c.look(
                        details.delta.dx * .004,
                        details.delta.dy * .003,
                      )
                    : null,
                child: RepaintBoundary(
                  child:
                      (widget.hardwareRendering
                      ? gpu.cafeSurface
                      : _canvasSurface)(
                        CafeRenderer(
                          onTiming: widget.onRenderTiming,
                          onPresented:
                              _deskEdgeEnabled &&
                                  !_deskWelcomeShown &&
                                  (wood != null || !widget.hardwareRendering)
                              ? _afterDeskPresented
                              : null,
                          cacheGeometry: widget.cacheGeometry,
                          detailCulling: widget.detailCulling,
                          reducedDetail: _reducedDetail,
                          letterAtlas: letterAtlas,
                          world: c.world,
                          use: c.useFrame,
                          useCamera: useCamera,
                          avatar: firstPerson ? const [] : c.avatar.faces,
                          camera: camera,
                          wood: wood,
                          sign: sign,
                          walnut: walnut,
                          limestone: limestone,
                          woven: woven,
                          knit: knit,
                          plaster: plaster,
                          artwork: artwork,
                          gravel: gravel,
                          earth: earth,
                          fieldstone: fieldstone,
                          tree: tree,
                          flowers: flowers,
                          blossom: blossom,
                          lawn: lawn,
                          framedArt: framedArt,
                          time: sceneTime,
                          localTime: widget.moment ?? localTime,
                          teaFilled: c.teaFilled,
                          bellAt: c.bellAt,
                          teaAt: c.teaAt,
                        ),
                      ),
                ),
              ),
            ),
            if (_litDeskItems.isNotEmpty && _deskEdgeEnabled)
              _deskEdgeLayer(camera, size),
            ...markers,
            if (c.atWindowDesk &&
                widget.interactive &&
                widget.onItemActivated != null &&
                !looking &&
                !widget.editing &&
                !c.using &&
                c.heldId == null &&
                c.contextId == null)
              ..._deskItemMarkers(camera, size),
            if (widget.deskAction case final action?)
              _deskButton(size, camera, action),
          ],
        );
      },
    ),
  );
}

Widget _canvasSurface(CafeRenderer painter) =>
    CustomPaint(painter: painter, size: Size.infinite);
