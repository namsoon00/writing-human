import 'dart:ui' as ui;
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';

import '../cafe/cafe_camera.dart';
import '../cafe/cafe_avatar.dart';
import '../cafe/cafe_models.dart';
import '../cafe/cafe_home.dart';
import '../cafe/cafe_frame_budget.dart';
import '../cafe/cafe_atmosphere.dart';
import '../cafe/cafe_materials.dart';
import '../cafe/cafe_object_preview.dart';
import '../cafe/cafe_sign_atlas.dart';
import '../source/cafe_recommended_books.dart';
import '../cafe/cafe_watercolor.dart';
import '../cafe/cafe_renderer.dart';
import '../cafe/cafe_space.dart';
import '../cafe/cafe_gpu_stub.dart'
    if (dart.library.js_interop) '../cafe/cafe_gpu_web.dart'
    as gpu;
import '../cafe/cafe_view_controller.dart';
import '../cafe/cafe_visit.dart';
import '../cafe/cafe_world.dart';
import '../cafe/cafe_tea.dart';
import '../cafe/cafe_walk.dart';
import '../cafe/cafe_body.dart';
import 'cafe_desk_edge.dart';
import 'cafe_moving_hint.dart';
import 'paper.dart';

/// A room seen at eye level from a desk and from behind the avatar on foot.
class CafeScene extends StatefulWidget {
  const CafeScene({
    super.key,
    required this.controller,
    this.interactive = true,
    this.deskOnly = false,
    this.onSeatSelected,
    this.onTargetSelected,
    this.onWrite,
    this.editing = false,
    this.placingId,
    this.previewObjectId,
    this.onObjectSelected,
    this.onObjectPlaced,
    this.onItemActivated,
    this.onWalk,
    this.onPutDown,
    this.moment,
    this.clock = DateTime.now,
    this.deskSource,
    this.deskLine,
    this.deskWriting = '',
    this.deskAction,
    this.onReadDeskSource,
    this.showWritingMarker = true,
    this.teaRest = false,
    this.teaPreview,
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
  final CafeLineBookmark? deskLine;
  final String deskWriting;
  final Widget? deskAction;
  final VoidCallback? onReadDeskSource;
  final bool showWritingMarker, teaRest;
  final CafeTea? teaPreview;
  final CafeViewController controller;
  final bool interactive, deskOnly;
  final bool editing;
  final String? placingId, previewObjectId;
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
  final _frameBudget = CafeFrameBudget();
  final focus = FocusNode(debugLabel: '카페 둘러보기');
  late final AnimationController travel;
  late final AnimationController useAnimation;
  Duration? _lastSeatedUseFrame;
  int useRequest = 0;
  double lastTravelTime = 0;
  CafeWalkJourney? travelMotion;
  late final Ticker keyboard;
  late final AnimationController _deskEdge;
  bool _scenePresented = false, _presentationQueued = false;
  bool _deskWelcomeShown = false, _welcoming = false;
  Object? _selectedEdge;
  Object? _edgeKey;
  Timer? _edgeTimer;
  Timer? _movingHintTimer, _movingHintExpiry;
  final _shownWhileWalking = <Object>{};
  CafeMovingHint? _movingHint;
  CafeWorld? _movingHintWorld;
  Size? _movingHintSize;
  int _movingProbe = 0;
  List<CafeItemEdge> _itemEdges = const [];
  Object? _avatarEdgeKey;
  CafeItemEdge? _avatarEdge;
  late final AnimationController gaitRecovery;
  int settledRequest = 0;
  final heldKeys = <LogicalKeyboardKey>{};
  double keySpeed = 0, keyElapsed = 0;
  // The two drag regions have separate recognizers so the second thumb can
  // turn the camera without changing the first thumb's movement vector.
  final _stick = ValueNotifier<({Offset origin, Offset offset})?>(null);
  Offset _axis = Offset.zero;
  bool? _leftLooks;
  bool _heldWithoutAction = false;
  bool get _canSteer {
    final c = widget.controller;
    return widget.interactive &&
        !widget.editing &&
        widget.previewObjectId == null &&
        c.seat == null &&
        !c.resting &&
        !c.using &&
        c.heldId == null &&
        !c.travelling;
  }

  bool get _acceptSceneTap =>
      widget.interactive &&
      !keyboard.isActive &&
      _stick.value == null &&
      !looking;

  void _configureSteeringDrag(_CafeSingleFingerDrag drag, Offset origin) {
    drag
      ..dragStartBehavior = DragStartBehavior.down
      ..onStart = (details) {
        if (!_canSteer) return;
        _leftLooks = details.kind != ui.PointerDeviceKind.touch;
        if (_leftLooks == true) {
          _looking(true);
        } else {
          _startStick(origin + details.localPosition);
        }
      }
      ..onUpdate = (details) {
        if (_leftLooks == true) {
          _queueLook(details.delta);
        } else if (_stick.value case final stick?) {
          _steer(origin + details.localPosition - stick.origin);
        }
      }
      ..onEnd = (_) {
        _endSteeringDrag();
      }
      ..onCancel = _endSteeringDrag;
  }

  void _startStick(Offset origin) {
    _cancelEdgeWork();
    setState(() => _stick.value = (origin: origin, offset: Offset.zero));
    if (!keyboard.isActive) {
      keySpeed = keyElapsed = 0;
      keyboard.start();
    }
    _syncCalm();
  }

  void _endSteeringDrag() {
    final looking = _leftLooks;
    _leftLooks = null;
    if (looking == true) {
      _finishLook();
    } else if (looking == false) {
      _releaseStick();
    }
  }

  void _steer(Offset displacement) {
    final stick = _stick.value;
    if (stick == null) return;
    const travel = 30.0, dead = 5.0;
    final offset = Offset.fromDirection(
      displacement.direction,
      math.min(travel, displacement.distance),
    );
    final strength = ((offset.distance - dead) / (travel - dead)).clamp(
      0.0,
      1.0,
    );
    _axis = Offset.fromDirection(offset.direction, strength);
    // Keep a little slack for a normal flick. After a long drag the thumb
    // only needs to cross one control radius to change direction.
    const reach = travel + 10;
    final origin = displacement.distance > reach
        ? stick.origin +
              displacement -
              Offset.fromDirection(offset.direction, reach)
        : stick.origin;
    _stick.value = (origin: origin, offset: offset);
  }

  void _releaseStick() {
    if (_stick.value == null) return;
    _stick.value = null;
    _axis = Offset.zero;
    if (heldKeys.isEmpty) _stopKeys();
    _flushLook();
    setState(() {});
    _syncCalm();
  }

  void _stopKeys() {
    _clearMovingHint();
    _stick.value = null;
    _axis = Offset.zero;
    heldKeys.clear();
    keyboard.stop();
    keySpeed = 0;
    keyElapsed = 0;
    if (widget.controller.steering && !widget.controller.travelling) {
      widget.controller.stopWalking(smooth: true);
    }
  }

  // Navigation can mute our ticker before its next frame. Drop input at once
  // and settle after the widget tree has finished rebuilding.
  void _interruptManualWalk() {
    if (!keyboard.isActive) return;
    _clearMovingHint();
    heldKeys.clear();
    _axis = Offset.zero;
    keySpeed = keyElapsed = 0;
    keyboard.stop();
    final controller = widget.controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || keyboard.isActive) return;
      _stick.value = null;
      if (identical(controller, widget.controller) &&
          !controller.travelling &&
          controller.steering) {
        controller.stopWalking(smooth: true);
      }
    });
  }

  void _focusChanged() {
    if (!focus.hasFocus && heldKeys.isNotEmpty) {
      heldKeys.clear();
      if (_stick.value == null) _stopKeys();
    }
  }

  void _keyFrame(Duration elapsed) {
    if (!widget.interactive ||
        widget.editing ||
        !appActive ||
        (heldKeys.isEmpty && (_stick.value == null || !_canSteer)) ||
        widget.controller.using ||
        widget.controller.heldId != null) {
      _stopKeys();
      return;
    }
    final now = elapsed.inMicroseconds / 1000000;
    final interval = now - keyElapsed;
    keyElapsed = now;
    if (interval <= 0) return;
    // Regular dropped frames keep their elapsed movement. Fade out catch-up
    // after a longer interruption without a step change at the threshold.
    const fullWindow = .24;
    final recovery = CafeBody.ease((interval - fullWindow) / .36);
    final dt = math.min(interval, fullWindow - .115 * recovery);

    bool held(LogicalKeyboardKey a, [LogicalKeyboardKey? b]) =>
        heldKeys.contains(a) || (b != null && heldKeys.contains(b));
    final side =
        _axis.dx +
        (held(LogicalKeyboardKey.keyD) ? 1.0 : 0.0) -
        (held(LogicalKeyboardKey.keyA) ? 1.0 : 0.0);
    final ahead =
        -_axis.dy +
        (held(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp)
            ? 1.0
            : 0.0) -
        (held(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown)
            ? 1.0
            : 0.0);
    final length = math.sqrt(side * side + ahead * ahead);
    // A simultaneous look takes priority over the automatic camera lead.
    if (widget.controller.steering) _flushLook();
    final targetSpeed = CafeBody.walkSpeed * math.min(1.0, length);
    if (length > 0) {
      // Integrate the ramp up to the instant it reaches the desired speed.
      final previous = keySpeed;
      final rate = targetSpeed >= previous ? 1.15 : 3.5;
      final rampTime = math.min(dt, (targetSpeed - previous).abs() / rate);
      keySpeed += (targetSpeed - previous).clamp(-rate * dt, rate * dt);
      final distance =
          (previous + keySpeed) * .5 * rampTime + targetSpeed * (dt - rampTime);
      if (!MediaQuery.disableAnimationsOf(context)) {
        sceneTime += dt;
        widget.controller.effectTime = sceneTime;
      }
      widget.controller.freeStep(
        side / length * distance,
        ahead / length * distance,
        dt,
        animate: !MediaQuery.disableAnimationsOf(context),
      );
    } else {
      keySpeed = 0;
      if (widget.controller.steering) {
        widget.controller.stopWalking(smooth: true);
      }
    }
    _flushLook();
  }

  double sceneTime = 0;
  Timer? wallClock;
  late DateTime localTime = widget.clock();
  bool appActive = true;
  bool looking = false;
  Object? markerKey;
  CafeTarget? markerTarget;
  Offset? markerPoint;
  void _looking(bool value) {
    if (looking == value) return;
    if (value) _cancelEdgeWork();
    setState(() => looking = value);
    _syncCalm();
  }

  void _sampleMotionFrames(List<ui.FrameTiming> timings) {
    if (!mounted ||
        !appActive ||
        !(looking || keyboard.isActive || travel.isAnimating) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    final before = _frameBudget.economy;
    for (final timing in timings) {
      // The renderer can fall behind even when the input ticker itself
      // keeps firing on schedule.
      _frameBudget.sample(timing.totalSpan.inMicroseconds / 1000000);
    }
    if (_frameBudget.economy != before) setState(() {});
  }

  int? _lookFrame;
  double _lookDx = 0, _lookDy = 0;

  void _queueLook(Offset delta) {
    // Keep fine adjustments precise, including on narrow phone screens.
    _lookDx += delta.dx * .0052;
    _lookDy += delta.dy * .0036;
    // The steering tick already requests a frame. Consume the look there
    // instead of queuing a second callback between the same two paints.
    if (keyboard.isActive) return;
    _lookFrame ??= SchedulerBinding.instance.scheduleFrameCallback((_) {
      _lookFrame = null;
      if (mounted && appActive) _flushLook();
    });
  }

  void _flushLook() {
    final dx = _lookDx, dy = _lookDy;
    if (dx == 0 && dy == 0) return;
    _lookDx = 0;
    _lookDy = 0;
    widget.controller.lookAround(dx, dy);
  }

  void _finishLook() {
    if (_lookFrame case final frame?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
      _lookFrame = null;
    }
    _flushLook();
    _looking(false);
  }

  void _updateLocalTime() {
    final now = widget.moment ?? widget.clock();
    if (mounted) setState(() => localTime = now);
    widget.controller.updateSeason(CafeSeason.at(now));
  }

  CafeUseFrame? _visibleInfusion(CafeViewController controller, bool preview) {
    if (!controller.atWindowDesk ||
        widget.teaPreview != null ||
        preview ||
        widget.editing ||
        (!widget.interactive &&
            !controller.preparingDeskTea &&
            !widget.teaRest) ||
        MediaQuery.disableAnimationsOf(context)) {
      return null;
    }
    final tea = controller.space.deskTea;
    final now = widget.clock();
    final phase = (controller.effectTime / 4.6) % 1;
    if (tea.steeping(now)) {
      return CafeUseFrame(
        CafeDeskTea.potId,
        CafeUseKind.watchInfusion,
        progress: tea.infusionProgress(now),
        steamPhase: phase,
      );
    }
    final ready = tea.readyAt;
    if ((controller.preparingDeskTea || widget.teaRest) &&
        controller.space.amount(CafeDeskTea.cupId, fallback: 0) > 0 &&
        tea.cupTea == tea.leaves &&
        ready != null &&
        now.difference(ready) < const Duration(minutes: 2)) {
      return CafeUseFrame(
        CafeDeskTea.cupId,
        CafeUseKind.watchInfusion,
        progress: 1,
        steamPhase: phase,
      );
    }
    if ((controller.preparingDeskTea || widget.teaRest) &&
        tea.remaining > 0 &&
        ready != null &&
        now.difference(ready) < const Duration(minutes: 2)) {
      return CafeUseFrame(
        CafeDeskTea.potId,
        CafeUseKind.watchInfusion,
        progress: 1,
        steamPhase: phase,
      );
    }
    return null;
  }

  CafeCamera _teaView(CafeViewController controller, CafeCamera normal) {
    final use = controller.useFrame;
    if (!controller.atWindowDesk ||
        controller.writingDesk ||
        use == null ||
        controller.preparingDeskTea) {
      return normal;
    }
    final destination = switch (use.kind) {
      CafeUseKind.addTeaLeaves || CafeUseKind.fillTeapot => CafeDeskTea.potId,
      CafeUseKind.pourDeskTea => CafeDeskTea.cupId,
      CafeUseKind.emptyDeskCup ||
      CafeUseKind.emptyTeapot => CafeDeskTea.wasteId,
      _ => null,
    };
    final prop = controller.world.objects[destination];
    if (prop == null) return normal;
    final source = controller.world.objects[use.id];
    final midpoint = use.kind == CafeUseKind.fillTeapot && source != null
        ? CafePoint.lerp(prop.pivot, source.pivot, .24)
        : prop.pivot;
    final target = midpoint + const CafePoint(0, .08, 0) - normal.position;
    final view = CafeCamera(
      position: normal.position,
      yaw: math.atan2(target.x, -target.z),
      pitch: math.atan2(
        target.y,
        math.sqrt(target.x * target.x + target.z * target.z),
      ),
      lens: .91,
    );
    final p = use.progress;
    final blend = CafeBody.ease(p / .23) * (1 - CafeBody.ease((p - .75) / .25));
    return CafeCamera.interpolate(normal, view, blend * .81);
  }

  bool _ambientAnimating = false;
  Timer? _ambientTimer;

  void _scheduleAmbientFrame(Duration delay) {
    _ambientTimer ??= Timer(delay, () {
      _ambientTimer = null;
      if (!mounted || !_ambientAnimating) return;
      setState(() => sceneTime += delay.inMilliseconds / 1000);
      widget.controller.effectTime = sceneTime;
      // Give input and rendering a quiet interval after this paint.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_ambientAnimating) return;
        final controller = widget.controller;
        final weather =
            controller.world.weather != CafeWeather.clear &&
            controller.space.atmosphere.weatherMotion;
        _scheduleAmbientFrame(
          Duration(
            milliseconds: _frameBudget.economy
                ? (weather ? 160 : 240)
                : (weather ? (_reducedDetail ? 90 : 45) : 180),
          ),
        );
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _interruptManualWalk();
    _syncCalm();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    appActive = state == AppLifecycleState.resumed;
    if (appActive && mounted) _updateLocalTime();
    _syncCalm();
    if (!appActive) {
      _cancelEdgeWork();
      _finishLook();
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
        if (mounted) _updateLocalTime();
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
        !widget.controller.settling &&
        heldKeys.isEmpty &&
        _stick.value == null &&
        ((widget.controller.world.weather != CafeWeather.clear &&
                widget.controller.space.atmosphere.weatherMotion) ||
            (widget.controller.inCourtyard &&
                ((widget.controller.camera.position -
                                const CafePoint(-1.25, 1.62, 1))
                            .length <
                        7 ||
                    widget.controller.space.home.mood == 2)) ||
            (!widget.controller.inCourtyard &&
                widget.controller.camera.forward.x < -.5) ||
            _visibleInfusion(widget.controller, false) != null);
    if (animate == _ambientAnimating) return;
    _ambientAnimating = animate;
    if (animate) {
      _scheduleAmbientFrame(const Duration(milliseconds: 100));
    } else {
      _ambientTimer?.cancel();
      _ambientTimer = null;
    }
  }

  int request = 0;
  List<ui.Image?> framedArt = [];
  ui.Image? letterAtlas;
  ({
    int day,
    String? pinned,
    String? source,
    String? title,
    String writing,
    String? line,
    String? credit,
    bool deskOnly,
  })?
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
    SchedulerBinding.instance.addTimingsCallback(_sampleMotionFrames);
    focus.addListener(_focusChanged);
    _deskEdge = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _selectedEdge = null;
            _welcoming = false;
          });
        }
      });
    keyboard = createTicker(_keyFrame);
    gaitRecovery = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..addListener(() => widget.controller.advanceSettle(gaitRecovery.value));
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
            final c = widget.controller;
            final elapsed = useAnimation.lastElapsedDuration;
            if (c.atWindowDesk &&
                c.writingDesk &&
                (_reducedDetail || _frameBudget.economy) &&
                elapsed != null &&
                useAnimation.value < 1) {
              if (_lastSeatedUseFrame != null &&
                  elapsed - _lastSeatedUseFrame! <
                      const Duration(milliseconds: 32)) {
                return;
              }
              _lastSeatedUseFrame = elapsed;
            }
            final frame = c.useFrame;
            final kind = frame?.kind;
            // Both tea and desk pens ease their own lift and contact phases.
            final tea = switch (kind) {
              CafeUseKind.sip ||
              CafeUseKind.refill ||
              CafeUseKind.addTeaLeaves ||
              CafeUseKind.fillTeapot ||
              CafeUseKind.pourDeskTea ||
              CafeUseKind.emptyDeskCup ||
              CafeUseKind.emptyTeapot ||
              CafeUseKind.sipDeskTea => true,
              _ => false,
            };
            final deskPen =
                c.writingDesk &&
                (kind == CafeUseKind.pickUp || kind == CafeUseKind.putDown) &&
                c.world.objects[frame?.id]?.parent == CafeWorld.penTrayId;
            c.advanceUse(
              tea || deskPen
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
    // The writing desk is visible immediately on arrival. Load its accent
    // materials alongside the primary textures, before revealing the room.
    if (_initialDeskView) {
      _accentsStarted = true;
      unawaited(_loadAccentMaterials());
    }
    unawaited(_loadModels());
    _refreshAtlas();
  }

  Future<void> _refreshAtlas() async {
    final home = widget.controller.space.home,
        date = widget.moment ?? defaultMoment;
    final source = widget.deskSource?.text;
    final line = widget.deskOnly ? home.lineBookmark : widget.deskLine;
    final key = (
      day: CafeEditorial.day(date),
      pinned: home.pinned,
      source: source,
      title: widget.deskSource?.title,
      writing: widget.deskWriting,
      line: line?.line,
      credit: line?.credit,
      deskOnly: widget.deskOnly,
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
      if (row == 0 && widget.deskOnly) {
        if (line != null) _paintBookLine(drawing, line);
        continue;
      }
      if (row == 0 && line != null) {
        _paintDeskLine(drawing, line);
        continue;
      }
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
          width: 535,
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
        final expand = Path()
          ..moveTo(617, 99)
          ..lineTo(687, 39)
          ..moveTo(633, 39)
          ..lineTo(687, 39)
          ..lineTo(687, 91);
        drawing.drawPath(
          expand,
          Paint()
            ..color = brandInk
            ..style = PaintingStyle.stroke
            ..strokeWidth = 13
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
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
    final ui.Image image;
    try {
      image = await picture.toImage(768, CafeWorld.letterRows * 384);
    } catch (error) {
      debugPrint('Cafe lettering unavailable: $error');
      if (mounted && generation == atlasGeneration) {
        setState(() => _entryAtlasReady = true);
      }
      return;
    } finally {
      picture.dispose();
    }
    if (!mounted || generation != atlasGeneration) {
      image.dispose();
      return;
    }
    final previous = letterAtlas;
    setState(() {
      letterAtlas = image;
      _entryAtlasReady = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous?.dispose();
    });
  }

  void _paintBookLine(Canvas canvas, CafeLineBookmark line) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 768, 512),
      Paint()..color = const Color(0xfffbefda),
    );
    canvas.drawRect(
      const Rect.fromLTWH(18, 20, 732, 472),
      Paint()
        ..color = const Color(0xffb18c65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    _paintAtlasText(
      canvas,
      '내가 남긴 한 줄',
      const Offset(48, 65),
      width: 672,
      size: 87,
      lines: 1,
      lineHeight: 1.25,
      color: brandInk,
    );
    _paintAtlasText(
      canvas,
      line.line.replaceAll(RegExp(r'\s+'), ' ').trim(),
      const Offset(48, 246),
      width: 590,
      size: 86,
      lines: 1,
      lineHeight: 1.25,
      color: brandInk,
    );
    canvas.drawPath(
      Path()
        ..moveTo(666, 249)
        ..lineTo(708, 300)
        ..lineTo(666, 351),
      Paint()
        ..color = brandInk
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 12,
    );
  }

  void _paintDeskLine(Canvas canvas, CafeLineBookmark line) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 768, 512),
      Paint()..color = const Color(0xfffbefda),
    );
    final rule = Paint()
      ..color = const Color(0xffbe9e76)
      ..strokeWidth = 3;
    canvas.drawRect(
      const Rect.fromLTWH(19, 20, 730, 472),
      rule..style = PaintingStyle.stroke,
    );
    canvas.drawLine(const Offset(198, 370), const Offset(570, 370), rule);
    void write(String text, double top, double size, int lines) {
      _paintAtlasText(
        canvas,
        text,
        Offset(44, top),
        width: 680,
        size: size,
        lines: lines,
        color: brandInk,
        lineHeight: 1.18,
        align: TextAlign.center,
      );
    }

    write('내가 남긴 한 줄', 46, 48, 1);
    write(line.line.replaceAll(RegExp(r'\s+'), ' ').trim(), 127, 65, 2);
    if (line.credit.isNotEmpty) write(line.credit, 302, 45, 1);
    write('원문 펼치기  ›', 395, 50, 1);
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
    TextAlign align = TextAlign.start,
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
      textAlign: align,
    )..layout(minWidth: align == TextAlign.center ? width : 0, maxWidth: width);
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
      title.paint(
        canvas,
        Offset((768 - title.width) / 2, row * CafeSignAtlas.rowHeight + 65),
      );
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
      caption.paint(
        canvas,
        Offset((768 - caption.width) / 2, row * CafeSignAtlas.rowHeight + 218),
      );
      title.dispose();
      caption.dispose();
    }
    final bookTitles = [
      for (final book in cafeRecommendedBooks) book.title,
      '원문 찾기',
    ];
    for (final (index, name) in bookTitles.indexed) {
      final label = CafeSignAtlas.bookLabel(index);
      canvas.drawRect(label, Paint()..color = const Color(0xfff0e3c6));
      canvas.drawRect(
        label.deflate(5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xffaf9469),
      );
      final title = TextPainter(
        text: TextSpan(
          text: name,
          style: const TextStyle(
            fontFamily: appFontFamily,
            fontFamilyFallback: appFontFallback,
            fontSize: 23,
            height: 1.12,
            color: Color(0xff382619),
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(minWidth: label.width - 20, maxWidth: label.width - 20);
      title.paint(
        canvas,
        Offset(label.left + 10, label.center.dy - title.height / 2),
      );
      title.dispose();
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      CafeSignAtlas.width,
      CafeSignAtlas.height,
    );
    picture.dispose();
    return image;
  }

  bool _entryMaterialsReady = false, _accentMaterialsReady = false;
  bool _entryModelsReady = false, _entryAtlasReady = false;
  bool _deskEntryPresented = false;
  bool get _initialDeskView =>
      widget.deskOnly &&
      widget.controller.writingDesk &&
      widget.controller.atWindowDesk &&
      !widget.controller.preparingDeskTea &&
      !widget.controller.selectingDeskPen &&
      !widget.teaRest;
  bool get _deskEntryAssetsReady =>
      _entryMaterialsReady &&
      _accentMaterialsReady &&
      _entryModelsReady &&
      _entryAtlasReady;
  Timer? _materialTimer;

  Future<void> _loadModels() async {
    try {
      final models = await CafeModels.load(
        includeAvatars: !widget.controller.writingDesk,
      );
      if (mounted) widget.controller.useModels(models);
    } catch (error) {
      debugPrint('Cafe model bundle unavailable: $error');
    } finally {
      if (mounted && !_entryModelsReady) {
        setState(() => _entryModelsReady = true);
      }
    }
  }

  Future<void> _loadMaterials() async {
    final List<ui.Image?> images;
    try {
      images = await Future.wait([
        _paintedWood(),
        _makeSign(),
        CafeWatercolor.stone(),
        _texture('cafe-watercolor-tree.webp').then<ui.Image?>(
          (image) async => image ?? await CafeWatercolor.tree(),
        ),
        _texture('cafe-watercolor-flowers.webp').then<ui.Image?>(
          (image) async => image ?? await CafeWatercolor.flowers(),
        ),
      ], cleanUp: (image) => image?.dispose());
    } catch (error) {
      debugPrint('Cafe entry materials unavailable: $error');
      if (mounted) {
        setState(() => _entryMaterialsReady = true);
        _scheduleAccentMaterials(Duration.zero);
      }
      return;
    }
    if (!mounted) {
      for (final image in images) {
        image?.dispose();
      }
      return;
    }
    setState(() {
      wood = images[0];
      sign = images[1];
      limestone = images[2];
      tree = images[3];
      flowers = images[4];
      _entryMaterialsReady = true;
    });
    // Noninteractive previews also need their materials. The live scene
    // starts this pass after presenting the entrance, with a time fallback.
    _scheduleAccentMaterials(
      Duration(milliseconds: widget.interactive ? 700 : 0),
    );
  }

  bool _accentsStarted = false;
  void _scheduleAccentMaterials(Duration delay) {
    if (!_entryMaterialsReady || _accentsStarted) return;
    _materialTimer?.cancel();
    _materialTimer = Timer(delay, () {
      _materialTimer = null;
      if (!mounted || _accentsStarted) return;
      _accentsStarted = true;
      unawaited(_loadAccentMaterials());
    });
  }

  Future<void> _loadAccentMaterials() async {
    final List<ui.Image?> images;
    try {
      images = await Future.wait([
        _paintedWood(walnut: true),
        CafeWatercolor.linen(),
        CafeWatercolor.plaster(),
        CafeMaterials.artwork(),
        CafeWatercolor.gravel(),
        _texture('cafe-art-botanical.webp', width: 1024),
        _texture('cafe-art-pond.webp', width: 1024),
        _texture('cafe-art-book.webp', width: 1024),
        CafeWatercolor.blossom(),
        CafeWatercolor.lawn(),
        CafeMaterials.knit(),
        CafeWatercolor.earth(),
        CafeWatercolor.fieldstone(),
      ], cleanUp: (image) => image?.dispose());
    } catch (error) {
      debugPrint('Cafe accent materials unavailable: $error');
      if (mounted) setState(() => _accentMaterialsReady = true);
      return;
    }
    if (!mounted) {
      for (final image in images) {
        image?.dispose();
      }
      return;
    }
    setState(() {
      walnut = images[0];
      woven = images[1];
      plaster = images[2];
      artwork = images[3];
      gravel = images[4];
      framedArt = images.sublist(5, 8);
      blossom = images[8];
      lawn = images[9];
      knit = images[10];
      earth = images[11];
      fieldstone = images[12];
      _accentMaterialsReady = true;
    });
  }

  @override
  void didUpdateWidget(CafeScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller || !_canSteer) {
      _interruptManualWalk();
    }
    if (oldWidget.controller != widget.controller) {
      if (_lookFrame case final frame?) {
        SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
      }
      _lookFrame = null;
      _lookDx = _lookDy = 0;
      oldWidget.controller.removeListener(_changed);
      travel.stop();
      useAnimation.stop();
      gaitRecovery.stop();
      _scenePresented = false;
      _deskEntryPresented = false;
      _entryModelsReady = false;
      _deskWelcomeShown = false;
      oldWidget.controller.cancelUse();
      settledRequest = widget.controller.settleRequest;
      useRequest = widget.controller.useRequest;
      request = widget.controller.request;
      widget.controller.addListener(_changed);
      unawaited(_loadModels());
    }
    if (oldWidget.controller != widget.controller || !widget.interactive) {
      _cancelEdgeWork();
      _deskEdge.stop();
      _selectedEdge = null;
      _welcoming = false;
    }
    if (oldWidget.deskOnly != widget.deskOnly ||
        oldWidget.deskLine != widget.deskLine ||
        oldWidget.deskSource != widget.deskSource ||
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
            CafeUseKind.sipDeskTea => 6900,
            CafeUseKind.addTeaLeaves => 4200,
            CafeUseKind.fillTeapot || CafeUseKind.pourDeskTea => 6500,
            CafeUseKind.emptyDeskCup || CafeUseKind.emptyTeapot => 5200,
            CafeUseKind.refill => 4800,
            CafeUseKind.water => 3900,
            CafeUseKind.putDown => cup ? 2200 : 1700,
            CafeUseKind.pickUp => cup ? 1550 : 1300,
            CafeUseKind.open || CafeUseKind.close => 1250,
            CafeUseKind.write => 650,
            CafeUseKind.stackStone => 2300,
            _ => 1150,
          },
        );
        _lastSeatedUseFrame = null;
        useAnimation.forward(from: 0);
      }
    }
    if (!c.using && useAnimation.isAnimating) useAnimation.stop();
    if (request != c.request) {
      request = c.request;
      travel.stop();
      lastTravelTime = 0;
      travelMotion = null;
      if (c.destination != null) {
        if (MediaQuery.disableAnimationsOf(context)) {
          c.updateCamera(c.destination!);
          c.finishTravel();
        } else {
          final velocity = c.walkVelocity;
          final route = cafeWalkRoute(
            [c.camera, ...c.journey],
            c.world,
            velocity: velocity,
          );
          final motion = CafeWalkJourney(
            route,
            speed: c.targetWalkSpeed,
            velocity: velocity,
            destinationWorld: c.strolling ? null : c.world,
          );
          travelMotion = motion;
          travel.duration = Duration(
            milliseconds: (motion.seconds * 1000).round(),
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

  bool get _showItemEdges =>
      widget.interactive &&
      appActive &&
      !looking &&
      _scenePresented &&
      widget.placingId == null &&
      widget.previewObjectId == null;

  void _afterScenePresented({bool revealDesk = false}) {
    if (!mounted || _presentationQueued) return;
    _presentationQueued = true;
    final controller = widget.controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _presentationQueued = false;
      if (!mounted || widget.controller != controller || !widget.interactive) {
        return;
      }
      final welcome =
          (!_initialDeskView || revealDesk || _deskEntryPresented) &&
          !widget.editing &&
          controller.atWindowDesk &&
          !controller.selectingDeskPen &&
          !_deskWelcomeShown &&
          (wood != null || !widget.hardwareRendering);
      final reveal =
          revealDesk && _deskEntryAssetsReady && !_deskEntryPresented;
      if (_scenePresented && !welcome && !reveal) return;
      setState(() {
        _scenePresented = true;
        if (reveal) _deskEntryPresented = true;
        if (welcome) _deskWelcomeShown = true;
      });
      _scheduleAccentMaterials(const Duration(milliseconds: 120));
      if (welcome) _flashEdge(null, welcome: true);
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _flashEdge(Object? action, {bool welcome = false}) {
    if (!_showItemEdges || MediaQuery.disableAnimationsOf(context)) return;
    setState(() {
      _selectedEdge = action;
      _welcoming = welcome;
    });
    _deskEdge.duration = Duration(milliseconds: welcome ? 1550 : 720);
    _deskEdge.forward(from: 0);
  }

  Object? _usableHit(CafeHit? hit) {
    if (hit == null) return null;
    final c = widget.controller;
    final object = c.world.objects[hit.objectId];
    if (object != null && _canUseObjectEdge(object)) return object.id;
    return widget.editing || widget.deskOnly ? null : hit.target;
  }

  bool _canUseObjectEdge(CafeObject object) {
    final c = widget.controller;
    if (c.selectingDeskPen) return c.world.deskPenFor(object.id) != null;
    if (c.preparingDeskTea) {
      return widget.onItemActivated != null &&
          const {
            CafeDeskTea.leafDishId,
            CafeDeskTea.kettleId,
            CafeDeskTea.potId,
            CafeDeskTea.cupId,
            CafeDeskTea.wasteId,
          }.contains(object.id);
    }
    if (object.id == CafeWorld.activeDeskPenId) return false;
    if (widget.deskOnly && !object.isWindowDeskProp) return false;
    if (widget.editing) {
      return object.id != CafeWorld.lineBookmarkId &&
          widget.onObjectSelected != null;
    }
    return widget.onItemActivated != null &&
        object.canUseFrom(c.camera.position, heldId: c.heldId);
  }

  Iterable<CafeFace> _edgeFaces(Object action, CafeCamera camera) {
    final c = widget.controller, world = c.world;
    if (action is CafeTarget) return world.facesForTarget(action);
    final id = action as String;
    final use = c.useFrame;
    if (use?.id == id) {
      final thirdPerson = c.usesActorForProps;
      return world.presentedObjectFaces(
        thirdPerson ? c.actorCamera : camera,
        use!,
        thirdPerson: thirdPerson,
      );
    }
    return world.facesForObject(id);
  }

  bool get _showMovingHint {
    if (!_scenePresented ||
        !appActive ||
        !widget.interactive ||
        widget.editing ||
        widget.previewObjectId != null) {
      return false;
    }
    final c = widget.controller;
    return (_canSteer &&
            keyboard.isActive &&
            (_axis != Offset.zero || heldKeys.isNotEmpty)) ||
        (c.travelling && c.walkSpeed > .05 && !c.using && c.heldId == null);
  }

  void _clearMovingHint() {
    _movingHintTimer?.cancel();
    _movingHintTimer = null;
    _movingHintExpiry?.cancel();
    _movingHintExpiry = null;
    _shownWhileWalking.clear();
    _movingHint = null;
    _movingHintWorld = null;
    _movingHintSize = null;
    _movingProbe = 0;
  }

  void _scheduleMovingHint(CafeWorld world, Size size) {
    if (!_showMovingHint || size.isEmpty) {
      if (_movingHintTimer != null || _movingHint != null) _clearMovingHint();
      return;
    }
    if (_movingHintWorld == world && _movingHintSize == size) return;
    _clearMovingHint();
    _movingHintWorld = world;
    _movingHintSize = size;
    _movingHintTimer = Timer(
      const Duration(milliseconds: 32),
      _sampleMovingHint,
    );
  }

  void _sampleMovingHint() {
    final c = widget.controller, size = _movingHintSize;
    if (!mounted ||
        !_showMovingHint ||
        !TickerMode.valuesOf(context).enabled ||
        c.world != _movingHintWorld ||
        size == null) {
      _clearMovingHint();
      return;
    }
    final world = c.world;
    if (!CafeRenderer.prepareMovingPick(world)) {
      _movingHintTimer = Timer(
        const Duration(milliseconds: 32),
        _sampleMovingHint,
      );
      return;
    }
    final camera = c.viewCamera, position = c.camera.position;
    final probe = CafeMovingHint.probePoint(
      size,
      _movingProbe++,
      camera,
      position,
      _movingHint,
    );
    final hit = CafeRenderer.pick(
      probe,
      camera,
      size,
      world,
      useCamera: c.actorCamera,
      moving: true,
    );
    final action = _usableHit(hit);
    CafeMovingHint? next;
    if (action != null &&
        hit != null &&
        CafeMovingHint.withinReach(hit.position, position)) {
      final previous = _movingHint;
      if (previous != null &&
          previous.action == action &&
          previous.placement(camera, position, size) != null) {
        next = previous;
      } else if (!_shownWhileWalking.contains(action)) {
        final label = _movingActionLabel(action);
        if (label != null) {
          final candidate = CafeMovingHint(
            action,
            label,
            hit.position,
            CafeRenderer.movingHintAnchor(world, action, hit.position),
          );
          if (candidate.placement(camera, position, size) != null) {
            next = candidate;
          }
        }
      }
    }
    if (next != _movingHint) {
      _movingHintExpiry?.cancel();
      _movingHintExpiry = null;
      setState(() => _movingHint = next);
      if (next != null) {
        _shownWhileWalking.add(next.action);
        _movingHintExpiry = Timer(const Duration(milliseconds: 1100), () {
          _movingHintExpiry = null;
          if (mounted) setState(() => _movingHint = null);
        });
      }
    }
    _movingHintTimer = Timer(
      _frameBudget.economy
          ? const Duration(milliseconds: 240)
          : CafeMovingHint.interval,
      _sampleMovingHint,
    );
  }

  String? _movingActionLabel(Object action) {
    final c = widget.controller;
    if (action is CafeTarget) {
      return action == CafeTarget.pond ? '금붕어 보기' : action.action;
    }
    if (action is! String) return null;
    final object = c.world.objects[action];
    if (object == null) return null;
    if (action == CafeWorld.stonePagodaId || action == CafeWorld.stoneStackId) {
      return c.space.stackedStones == CafeSpace.stoneStackLimit
          ? '돌탑 보기'
          : '돌 쌓기';
    }
    if (action == CafeWorld.stoneLanternId) return object.useLabel(c.space);
    if (action == CafeWorld.diaryId) return '달력 펼치기';
    if (action == 'sound.musicbox') return '음악 상자 열기';
    if (action.startsWith('ritual.')) return '쪽지 읽기';
    return switch (object.type) {
      CafeItemType.chair => '앉기',
      CafeItemType.cup => '잔 들기',
      CafeItemType.volume
          when action == CafeWorld.dailyBookId ||
              cafeRecommendedBookForObject(action) != null =>
        '책 읽기',
      CafeItemType.volume => '책 들기',
      CafeItemType.pencil => '펜 들기',
      CafeItemType.notebook => '노트 펼치기',
      CafeItemType.plant => '물 주기',
      CafeItemType.vase =>
        action == 'desk.window.vase' ? '꽃과 가지 고르기' : '가지 고르기',
      CafeItemType.lamp => c.space.state(action) ? '조명 끄기' : '조명 켜기',
      _ => object.label,
    };
  }

  void _cancelEdgeWork() {
    if (_edgeTimer == null) return;
    _edgeTimer!.cancel();
    _edgeTimer = null;
    _edgeKey = null;
  }

  List<CafeItemEdge> _visibleItemEdges(CafeCamera camera, Size size) {
    final c = widget.controller;
    final eye = c.camera, world = c.world;
    final key = (
      camera,
      eye,
      world,
      size,
      c.heldId,
      c.heldBookOpen,
      c.atWindowDesk,
      widget.deskOnly,
      widget.editing,
      widget.onItemActivated != null,
      widget.onObjectSelected != null,
    );
    if (_edgeKey == key) return _itemEdges;
    _cancelEdgeWork();
    _edgeKey = key;
    final candidates = _projectItemEdges(camera, size);
    if (!_canSteer) {
      return _itemEdges = candidates.nonNulls.toList();
    }

    // A stop can be a brief adjustment of the thumb. Wait for an idle view
    // before projecting outlines, then yield between small batches.
    _itemEdges = const [];
    final pending = candidates.iterator;
    final edges = <CafeItemEdge>[];
    void projectBatch() {
      if (!mounted ||
          !appActive ||
          !TickerMode.valuesOf(context).enabled ||
          !_canSteer ||
          looking ||
          keyboard.isActive ||
          _stick.value != null ||
          c.settling ||
          !identical(c.camera, eye) ||
          !identical(c.world, world) ||
          _edgeKey != key) {
        _cancelEdgeWork();
        return;
      }
      final budget = Stopwatch()..start();
      for (var count = 0; count < 8; count++) {
        if (!pending.moveNext()) {
          _edgeTimer = null;
          setState(() => _itemEdges = edges);
          return;
        }
        if (pending.current case final edge?) edges.add(edge);
        if (budget.elapsedMicroseconds >= 3200) break;
      }
      _edgeTimer = Timer(const Duration(milliseconds: 16), projectBatch);
    }

    _edgeTimer = Timer(const Duration(milliseconds: 150), projectBatch);
    return _itemEdges;
  }

  Iterable<CafeItemEdge?> _projectItemEdges(
    CafeCamera camera,
    Size size,
  ) sync* {
    final c = widget.controller, world = c.world;
    final near = c.camera.position;
    final actor = c.usesActorForProps ? c.actorCamera : null;
    final sightRange = c.atWindowDesk ? 2.35 : 3.5;
    final actions = <Object>[
      for (final object in world.objects.values)
        if (_canUseObjectEdge(object) &&
            (object.id == c.heldId ||
                (object.pivot - near).length <= sightRange))
          object.id,
      if (!widget.editing && !widget.deskOnly)
        for (final target in world.targets)
          if ((world.targetAnchor(target) - near).length < sightRange) target,
    ];
    CafeItemEdge? project(Object action) {
      final faces = _edgeFaces(action, camera);
      double? visibleDepth(Offset point) {
        final hit = CafeRenderer.pick(
          point,
          camera,
          size,
          world,
          use: c.useFrame,
          useCamera: actor,
        );
        return _usableHit(hit) == action
            ? camera.toView(hit!.position).z
            : null;
      }

      if (c.atWindowDesk && action == CafeWorld.windowFloorPlant) {
        // Keep the contour close to the pot at the desk. Leaves can still
        // indicate the action when the pot itself is out of view.
        final rim = world.objects[CafeWorld.windowFloorPlant]!.pivot.y + .24;
        final pot = CafeItemEdge.project(
          action,
          faces.where((face) => face.points.every((p) => p.y <= rim)),
          camera,
          size,
          visibleDepth: visibleDepth,
        );
        if (pot != null) return pot;
      }
      return CafeItemEdge.project(
        action,
        faces,
        camera,
        size,
        visibleDepth: visibleDepth,
      );
    }

    for (final action in actions) {
      yield project(action);
    }
  }

  String? _nearbyDeskItem(Offset touch, CafeCamera camera, Size size) {
    String? closest;
    var distance = 23.0 * 23;
    for (final edge in _visibleItemEdges(camera, size)) {
      final action = edge.action;
      if (action is! String) continue;
      if (action == CafeWorld.penTrayId && widget.controller.writingDesk) {
        // The penholder is hollow. A tap between its rim and pens can land
        // behind it on the tabletop, though it is still on the cup outline.
        if (edge.bounds.deflate(2).contains(touch)) return action;
        continue;
      }
      if (widget.controller.writingDesk &&
          widget.controller.world.deskPenFor(action) != null &&
          (!widget.controller.selectingDeskPen ||
              !edge.bounds.inflate(5).contains(touch))) {
        continue;
      }
      final next = (edge.anchor - touch).distanceSquared;
      if (next >= distance) continue;
      closest = action;
      distance = next;
    }
    return closest;
  }

  bool _activateItem(String id) {
    if (!_acceptSceneTap) return false;
    final accepted = widget.onItemActivated?.call(id) == true;
    if (accepted) _flashEdge(id);
    return accepted;
  }

  CafeItemEdge? _avatarCutout(CafeCamera camera, Size size) {
    final c = widget.controller;
    if (c.firstPerson) return null;
    final avatar = c.visibleAvatarFaces();
    final key = (camera, size, avatar);
    if (_avatarEdgeKey != key) {
      _avatarEdgeKey = key;
      _avatarEdge = CafeItemEdge.project('avatar', avatar, camera, size);
    }
    return _avatarEdge;
  }

  Widget _paintItemEdges(
    List<CafeItemEdge> edges,
    CafeItemEdge? avatar, {
    required List<CafeItemEdge> nearby,
    bool pulse = false,
  }) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        key: ValueKey(pulse ? 'cafe-item-edge-pulse' : 'cafe-item-edges'),
        painter: CafeDeskEdgePainter(
          edges,
          pulse ? _deskEdge : const AlwaysStoppedAnimation(1.0),
          selected: pulse ? _selectedEdge : null,
          welcome: pulse && _welcoming,
          pulseOnly: pulse,
          avatar: avatar,
          nearby: nearby,
        ),
      ),
    ),
  );

  List<Widget> _itemEdgeSemantics(List<CafeItemEdge> edges) => [
    for (final edge in edges)
      if (edge.action case final String id
          when id != 'ritual.window.today' || widget.onReadDeskSource == null)
        Positioned(
          left: edge.anchor.dx - 24,
          top: edge.anchor.dy - 24,
          width: 48,
          height: 48,
          child: Semantics(
            key: ValueKey('cafe-item-action-$id'),
            identifier: 'cafe-geometry-action-$id',
            button: true,
            label: widget.controller.world.objects[id]!.useLabel(
              widget.controller.space,
            ),
            hint: id == CafeWorld.lineBookmarkId
                ? widget.controller.space.home.lineBookmark?.line
                : null,
            onTap: () {
              if (widget.editing) {
                widget.onObjectSelected?.call(id);
              } else {
                _activateItem(id);
              }
            },
            // The geometry gesture owns pointer hits. Overlapping accessible
            // bounds must not intercept a tap on a neighbouring pen.
            child: const SizedBox.expand(),
          ),
        ),
  ];

  void _travelFrame() {
    final motion = travelMotion;
    if (motion == null) return;
    final seconds = travel.value * motion.seconds;
    // A new destination may reset the animation at its same starting point.
    // Wait for elapsed time so that this sample keeps the incoming gait.
    if (seconds <= lastTravelTime && !travel.isCompleted) return;
    final interval = seconds - lastTravelTime;
    final dt = interval.clamp(.001, .2);
    lastTravelTime = seconds;
    if (!MediaQuery.disableAnimationsOf(context)) {
      sceneTime += dt;
      widget.controller.effectTime = sceneTime;
    }
    final frame = motion.at(seconds);
    if (frame.walking) _frameBudget.sample(interval);
    widget.controller.advanceCamera(
      frame.camera,
      dt: dt,
      walking: frame.walking,
      paced: frame.paced,
    );
    if (travel.isCompleted) {
      travelMotion = null;
      widget.controller.finishTravel();
    }
  }

  void _activate(CafeTarget target) {
    if (!_acceptSceneTap) return;
    final c = widget.controller;
    c.effectTime = sceneTime;
    if (c.travelling || c.using) return;
    if (widget.onTargetSelected != null) {
      widget.onTargetSelected!(target);
    } else if (target.seat != null) {
      widget.onSeatSelected?.call(target.seat!);
    }
  }

  ({double left, double top, double width}) _deskButtonPlacement(
    Size size,
    CafeCamera camera,
  ) {
    final desk = widget.controller.world.objects['desk.window.book']!;
    final across = CafePoint(math.cos(desk.yaw), 0, math.sin(desk.yaw));
    final depth = CafePoint(math.sin(desk.yaw), 0, -math.cos(desk.yaw));
    final center = desk.pivot + const CafePoint(0, .031, 0);
    final world = widget.controller.world;
    final halfWidth = widget.controller.writingDesk
        ? world.windowNotebookWidth / 2
        : .215;
    final halfDepth = widget.controller.writingDesk
        ? world.windowNotebookDepth / 2
        : .15;
    final corners = [
      for (final side in [-halfWidth, halfWidth])
        for (final end in [-halfDepth, halfDepth])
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
    return (
      left: (edge.$1 - width).clamp(8.0, maxLeft),
      top: (edge.$2 + 12).clamp(math.min(110.0, maxTop), maxTop),
      width: width,
    );
  }

  Widget _deskButton(Size size, CafeCamera camera, Widget child) {
    final placement = _deskButtonPlacement(size, camera);
    return Positioned(
      left: placement.left,
      top: placement.top,
      width: placement.width,
      child: child,
    );
  }

  Widget _deskSourceCard(
    CafeItemEdge edge,
    Size size,
    VoidCallback read, {
    Rect? bookBounds,
  }) {
    final bounds = edge.bounds.intersect(Offset.zero & size);
    final width = math.min(size.width, math.max(48.0, bounds.width));
    final height = math.min(size.height, math.max(48.0, bounds.height));
    final centeredTop = bounds.center.dy - height / 2;
    final top = bookBounds == null
        ? centeredTop
        : math.max(centeredTop, bookBounds.bottom);
    return Positioned(
      left: (bounds.center.dx - width / 2).clamp(0.0, size.width - width),
      top: top.clamp(0.0, size.height - height),
      width: width,
      height: height,
      child: TextButton(
        key: widget.deskLine == null
            ? const ValueKey('cafe-read-desk-original')
            : const ValueKey('cafe-open-desk-bookmark'),
        onPressed: read,
        style: TextButton.styleFrom(
          foregroundColor: brandInk,
          padding: EdgeInsets.zero,
          shape: const RoundedRectangleBorder(),
        ),
        child: Semantics(
          label: widget.deskLine == null ? '원문 읽기' : '원문 펼치기',
          hint: widget.deskLine?.line,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SchedulerBinding.instance.removeTimingsCallback(_sampleMotionFrames);
    _ambientTimer?.cancel();
    _materialTimer?.cancel();
    if (_lookFrame case final frame?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
    }
    wallClock?.cancel();
    _cancelEdgeWork();
    _clearMovingHint();
    keyboard.dispose();
    _stick.dispose();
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

  (CafeWorld, String, Size)? _previewKey;
  CafeCamera? _objectCamera;

  CafeCamera? _previewCamera(CafeViewController controller, Size size) {
    final id = widget.previewObjectId;
    if (id == null) {
      _previewKey = null;
      return null;
    }
    final key = (controller.world, id, size);
    if (key != _previewKey) {
      _previewKey = key;
      _objectCamera = cafeObjectPreview(
        controller.world,
        id,
        controller.camera.position,
        size,
      );
    }
    return _objectCamera;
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
                if (heldKeys.isEmpty && _stick.value == null) _stopKeys();
              } else if (event is KeyDownEvent &&
                  c.seat == null &&
                  !c.resting) {
                if (!keyboard.isActive) {
                  _cancelEdgeWork();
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
            if (widget.previewObjectId != null ||
                c.selectingDeskPen ||
                c.preparingDeskTea) {
              return;
            }
            if (key == LogicalKeyboardKey.arrowLeft) c.lookAround(.10, 0);
            if (key == LogicalKeyboardKey.arrowRight) c.lookAround(-.10, 0);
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
        final waitingForDesk = _initialDeskView && !_deskEntryPresented;
        final revealDesk = waitingForDesk && _deskEntryAssetsReady;
        final waitingForAssets = waitingForDesk && !revealDesk;
        final preview = _previewCamera(c, size);
        final camera =
            preview ??
            (widget.teaRest ? c.teaRestCamera : _teaView(c, c.viewCamera));
        final infusion =
            c.useFrame ??
            (widget.teaPreview == null
                ? _visibleInfusion(c, preview != null)
                : CafeUseFrame(
                    CafeDeskTea.potId,
                    CafeUseKind.addTeaLeaves,
                    tea: widget.teaPreview,
                  ));
        final firstPerson = preview != null || c.firstPerson;
        final canLook =
            widget.interactive &&
            preview == null &&
            !c.selectingDeskPen &&
            !c.preparingDeskTea;
        final useCamera = preview == null && c.usesActorForProps
            ? c.actorCamera
            : null;
        final still =
            !looking &&
            !c.travelling &&
            !keyboard.isActive &&
            _stick.value == null &&
            !c.settling;
        final compactAvatar =
            (_reducedDetail || _frameBudget.economy) &&
            (keyboard.isActive ||
                c.travelling ||
                c.settling ||
                (looking &&
                    !c.resting &&
                    c.heldId == null &&
                    c.seat == null)) &&
            !c.using;
        _scheduleMovingHint(c.world, size);
        final movingHint = _movingHint;
        final cuePlacement = movingHint?.placement(
          camera,
          c.camera.position,
          size,
        );
        final showEdges = _showItemEdges && still && !c.using;
        if (!showEdges) _cancelEdgeWork();
        final visibleEdges = showEdges
            ? _visibleItemEdges(camera, size)
            : const <CafeItemEdge>[];
        final pulseEdges =
            _showItemEdges &&
                !widget.editing &&
                still &&
                (_welcoming || _selectedEdge != null)
            ? [
                for (final edge in visibleEdges)
                  if (edge.action == _selectedEdge ||
                      (_welcoming &&
                          (edge.action == 'desk.window.book' ||
                              edge.action == 'ritual.window.today')))
                    edge,
                if (_selectedEdge case final action?)
                  if (c.using ||
                      !visibleEdges.any((edge) => edge.action == action))
                    ?CafeItemEdge.project(
                      action,
                      _edgeFaces(action, camera),
                      camera,
                      size,
                    ),
              ]
            : const <CafeItemEdge>[];
        final foregroundCutout = visibleEdges.isEmpty
            ? null
            : c.selectingDeskPen
            ? CafeItemEdge.project(
                CafeWorld.penTrayId,
                c.world.facesForObject(CafeWorld.penTrayId),
                camera,
                size,
              )
            : _avatarCutout(camera, size);
        final markers = <Widget>[];
        if (widget.interactive &&
            still &&
            !widget.editing &&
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
              label: preview != null
                  ? '선택한 물건을 가까이 보는 중'
                  : firstPerson
                  ? widget.deskSource == null
                        ? '앉은 자리. 끌어 둘러보고, 책상 위 물건을 눌러 이용해요.'
                        : '필사 책상. ${widget.deskSource!.title}. ${widget.deskSource!.text}'
                  : '3인칭 카페. 왼쪽 아래를 밀거나 바닥을 눌러 걸어요. 오른쪽을 끌어 둘러봐요.',
              child: RawGestureDetector(
                key: const ValueKey('cafe-third-person-view'),
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                gestures: {
                  if (widget.interactive)
                    _CafeSceneTap:
                        GestureRecognizerFactoryWithHandlers<_CafeSceneTap>(
                          _CafeSceneTap.new,
                          (tap) {
                            tap
                              ..canStart = () {
                                _heldWithoutAction = false;
                                return _acceptSceneTap;
                              }
                              ..onTapDown = (_) {
                                focus.requestFocus();
                              }
                              ..onTapUp = (details) {
                                if (_heldWithoutAction || !_acceptSceneTap) {
                                  return;
                                }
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
                                  final selected =
                                      c.world.objects[widget.placingId];
                                  if (selected != null) {
                                    final dir = CafeRenderer.ray(
                                      details.localPosition,
                                      camera,
                                      size,
                                    );
                                    final frame =
                                        selected.kind == CafeObjectKind.frame;
                                    final divisor = frame ? dir.z : dir.y;
                                    if (divisor.abs() > .00001) {
                                      final distance = frame
                                          ? (selected.pivot.z -
                                                    camera.position.z) /
                                                divisor
                                          : ((selected.kind ==
                                                            CafeObjectKind.floor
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
                                    widget.onObjectSelected?.call(
                                      hit!.objectId!,
                                    );
                                  }
                                  return;
                                }
                                if (hit?.objectId == CafeAvatar.id) return;
                                if (hit?.objectId != null &&
                                    _activateItem(hit!.objectId!)) {
                                  return;
                                }
                                if (c.atWindowDesk &&
                                    (hit?.objectId == 'desk.window.table' ||
                                        hit?.objectId == CafeWorld.teaTrayId ||
                                        (c.selectingDeskPen &&
                                            hit?.objectId ==
                                                CafeWorld.penTrayId))) {
                                  final id = _nearbyDeskItem(
                                    details.localPosition,
                                    camera,
                                    size,
                                  );
                                  if (id != null) _activateItem(id);
                                  return;
                                }
                                if (widget.deskOnly) return;
                                if (hit?.target != null) {
                                  final target = hit!.target!;
                                  _flashEdge(target);
                                  _activate(target);
                                } else if (hit?.floor == true) {
                                  if (widget.onWalk != null) {
                                    widget.onWalk!(hit!.position);
                                  } else {
                                    c.walkTo(hit!.position);
                                  }
                                }
                              };
                          },
                        ),
                  if (widget.interactive &&
                      !widget.editing &&
                      !c.travelling &&
                      !c.selectingDeskPen &&
                      _stick.value == null)
                    _CafeSceneLongPress:
                        GestureRecognizerFactoryWithHandlers<
                          _CafeSceneLongPress
                        >(_CafeSceneLongPress.new, (press) {
                          press.canStart = () => _acceptSceneTap;
                          press.objectAt = (position) {
                            final id =
                                _acceptSceneTap &&
                                    widget.onObjectSelected != null
                                ? CafeRenderer.pick(
                                    position,
                                    camera,
                                    size,
                                    c.world,
                                    use: c.useFrame,
                                    useCamera: useCamera,
                                  )?.objectId
                                : null;
                            _heldWithoutAction = id == null;
                            return id;
                          };
                          final desk = c.atWindowDesk && c.writingDesk;
                          press.onLongPressStart = (_) {
                            if (!desk &&
                                _acceptSceneTap &&
                                press.object != null) {
                              widget.onObjectSelected?.call(press.object!);
                            }
                          };
                          press.onLongPressEnd = (_) {
                            if (!desk ||
                                !_acceptSceneTap ||
                                press.object == null ||
                                !press.releasedNearOrigin ||
                                c.using) {
                              return;
                            }
                            if (press.shortPhysicalPress) {
                              // A slow render can let the long-press deadline
                              // run before a queued short touch is released.
                              _activateItem(press.object!);
                            } else {
                              widget.onObjectSelected?.call(press.object!);
                            }
                          };
                        }),
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child:
                          (widget.hardwareRendering && !waitingForAssets
                          ? gpu.cafeSurface
                          : _canvasSurface)(
                            CafeRenderer(
                              onTiming: widget.onRenderTiming,
                              waitingForAssets: waitingForAssets,
                              onPresented:
                                  widget.interactive &&
                                      (!_scenePresented ||
                                          revealDesk ||
                                          (c.atWindowDesk &&
                                              !_deskWelcomeShown &&
                                              (wood != null ||
                                                  !widget.hardwareRendering)))
                                  ? () => _afterScenePresented(
                                      revealDesk: revealDesk,
                                    )
                                  : null,
                              cacheGeometry: widget.cacheGeometry,
                              detailCulling: widget.detailCulling,
                              reducedDetail: _reducedDetail,
                              economy: _frameBudget.economy,
                              movingView: !still && !c.using,
                              letterAtlas: letterAtlas,
                              world: c.world,
                              use: infusion,
                              useCamera: useCamera,
                              avatar: firstPerson
                                  ? const []
                                  : c.visibleAvatarFaces(
                                      compact: compactAvatar,
                                    ),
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
                    if (canLook)
                      RawGestureDetector(
                        excludeFromSemantics: true,
                        behavior: HitTestBehavior.opaque,
                        gestures: {
                          _CafeSingleFingerDrag:
                              GestureRecognizerFactoryWithHandlers<
                                _CafeSingleFingerDrag
                              >(_CafeSingleFingerDrag.new, (drag) {
                                drag.dragStartBehavior = DragStartBehavior.down;
                                drag.onStart = (_) => _looking(true);
                                drag.onUpdate = (details) =>
                                    _queueLook(details.delta);
                                drag.onEnd = (_) => _finishLook();
                                drag.onCancel = _finishLook;
                              }),
                        },
                      ),
                    if (_canSteer && size.width > 100)
                      Positioned(
                        left: 32,
                        right: size.width * .5,
                        top: size.height * .55,
                        bottom: 0,
                        child: RawGestureDetector(
                          excludeFromSemantics: true,
                          behavior: HitTestBehavior.opaque,
                          gestures: {
                            _CafeSingleFingerDrag:
                                GestureRecognizerFactoryWithHandlers<
                                  _CafeSingleFingerDrag
                                >(
                                  _CafeSingleFingerDrag.new,
                                  (drag) => _configureSteeringDrag(
                                    drag,
                                    Offset(32, size.height * .55),
                                  ),
                                ),
                          },
                        ),
                      ),
                    if (_canSteer)
                      IgnorePointer(
                        child: ValueListenableBuilder(
                          valueListenable: _stick,
                          builder: (_, stick, _) => Stack(
                            children: [
                              if (stick != null)
                                Positioned(
                                  left: stick.origin.dx - 40,
                                  top: stick.origin.dy - 40,
                                  child: Container(
                                    key: const ValueKey('cafe-walk-stick'),
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0x224e4338),
                                      border: Border.all(
                                        color: const Color(0xacfff5de),
                                        width: 1.7,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Transform.translate(
                                      offset: stick.offset,
                                      child: const DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xd9fff4df),
                                        ),
                                        child: SizedBox.square(dimension: 24),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.onReadDeskSource case final read?)
                      for (final edge in visibleEdges)
                        if (edge.action == 'ritual.window.today')
                          _deskSourceCard(
                            edge,
                            size,
                            read,
                            bookBounds: visibleEdges
                                .where(
                                  (item) =>
                                      item.action == CafeWorld.sourceBookId &&
                                      item.bounds.center.dy <
                                          edge.bounds.center.dy,
                                )
                                .firstOrNull
                                ?.bounds,
                          ),
                  ],
                ),
              ),
            ),
            if (movingHint != null && cuePlacement != null)
              Positioned(
                left: 0,
                top: 0,
                width: movingHint.width,
                child: IgnorePointer(
                  child: Transform.translate(
                    offset: cuePlacement,
                    child: Semantics(
                      identifier: 'cafe-moving-item-hint',
                      label: movingHint.label,
                      excludeSemantics: true,
                      child: RepaintBoundary(
                        child: Text(
                          movingHint.label,
                          key: const ValueKey('cafe-moving-item-hint'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: appFontFamily,
                            fontFamilyFallback: appFontFallback,
                            fontSize: 15,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: Color(0xffffedce),
                            shadows: [
                              Shadow(
                                color: Color(0xe617100b),
                                blurRadius: 5,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (visibleEdges.isNotEmpty)
              _paintItemEdges(
                visibleEdges,
                foregroundCutout,
                nearby: visibleEdges,
              ),
            if (pulseEdges.isNotEmpty)
              _paintItemEdges(
                pulseEdges,
                foregroundCutout,
                nearby: visibleEdges,
                pulse: true,
              ),
            ..._itemEdgeSemantics(visibleEdges),
            ...markers,
            if (widget.deskAction case final action?)
              _deskButton(size, camera, action),
            if (waitingForDesk)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    key: ValueKey('cafe-desk-loading'),
                    color: paper,
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        child: const Text(
                          '카페 여는 중',
                          style: TextStyle(color: brandInk),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

// A small travel tolerance keeps a short look/steering motion from completing
// the scene's tap gesture. A second finger landing during a walk cannot arm it.
class _CafeSceneTap extends TapGestureRecognizer with _CafeSelectionGate {
  _CafeSceneTap()
    : super(preAcceptSlopTolerance: 6, postAcceptSlopTolerance: 6);
}

class _CafeSceneLongPress extends LongPressGestureRecognizer
    with _CafeSelectionGate {
  late String? Function(Offset) objectAt;
  String? object;
  Duration? _downTime;
  bool shortPhysicalPress = false;
  bool releasedNearOrigin = false;

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      _downTime = event.timeStamp;
      object = null;
      shortPhysicalPress = false;
      releasedNearOrigin = false;
    } else if (event is PointerUpEvent) {
      final elapsed = event.timeStamp - (_downTime ?? event.timeStamp);
      shortPhysicalPress =
          elapsed >= Duration.zero && elapsed < kLongPressTimeout;
      releasedNearOrigin =
          (event.localPosition - initialPosition!.local).distanceSquared <= 64;
    }
    super.handlePrimaryPointer(event);
  }

  @override
  void didExceedDeadline() {
    // A slow drag may still be below the pan threshold. Only take the
    // gesture away from steering and looking if a real object was held.
    object = objectAt(initialPosition!.local);
    if (object == null) {
      resolve(GestureDisposition.rejected);
      return;
    }
    super.didExceedDeadline();
  }
}

mixin _CafeSelectionGate on OneSequenceGestureRecognizer {
  bool Function()? canStart;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      canStart?.call() == true && super.isPointerAllowed(event);
}

// Each region owns its starting pointer. A second contact must never
// prolong the original thumb's walk or turn.
class _CafeSingleFingerDrag extends PanGestureRecognizer {
  int? _pointer;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      _pointer == null && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _pointer = event.pointer;
    super.addAllowedPointer(event);
  }

  @override
  bool isPointerPanZoomAllowed(PointerPanZoomStartEvent event) =>
      _pointer == null && super.isPointerPanZoomAllowed(event);

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    _pointer = event.pointer;
    super.addAllowedPointerPanZoom(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _pointer = null;
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    ui.PointerDeviceKind kind,
    double? deviceTouchSlop,
  ) => kind == ui.PointerDeviceKind.touch
      ? globalDistanceMoved.abs() > 9
      : super.hasSufficientGlobalDistanceToAccept(kind, deviceTouchSlop);
}

Widget _canvasSurface(CafeRenderer painter) =>
    CustomPaint(painter: painter, size: Size.infinite);
