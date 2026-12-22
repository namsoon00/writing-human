import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import 'cafe_camera.dart';
import 'cafe_models.dart';
import 'cafe_checkpoint.dart';
import 'cafe_avatar.dart';
import 'cafe_body.dart';
import 'cafe_chase_camera.dart';
import 'cafe_recorded_motion.dart';
import 'cafe_visit.dart';
import 'cafe_world.dart';
import 'cafe_walk.dart';
import 'cafe_yard.dart';
import 'cafe_space.dart';
import 'cafe_tea.dart';
import 'cafe_atmosphere.dart';

bool get cafeReducedDetail =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

class CafeViewController extends ChangeNotifier {
  CafeViewController({
    CafeSeat? seat,
    this.focusWindowDesk = false,
    this.deskBookmark = false,
    this.writingDesk = false,
    this.selectingDeskPen = false,
    this.preparingDeskTea = false,
    this.reducedDetail = false,
    int deskInk = 0,
    this.deskCover = 0,
    this.deskPaper = 0,
    CafeSpace space = const CafeSpace(),
    CafeSeason season = CafeSeason.summer,
    int? dailyBookIndex,
    this.recentBookIndex,
  }) : seat = seat?.availableSeat,
       camera = seat == null
           ? CafeCamera.entrance
           : CafeCamera.seated(seat.availableSeat),
       inCourtyard = seat == CafeSeat.garden,
       _space = space,
       _cafe = CafeWorld(
         space: space,
         deskBookmark: deskBookmark,
         writingDesk: writingDesk,
         deskInk: deskInk,
         deskCover: deskCover,
         deskPaper: deskPaper,
         reducedDetail: reducedDetail,
         season: season,
         dailyBookIndex: dailyBookIndex,
         recentBookIndex: recentBookIndex,
       ) {
    bodyYaw = camera.yaw;
    teaFilled = space.gardenTea;
    if (this.seat case final selected?) {
      camera = world.seatedCamera(selected, chairId: activeChairId);
    }
    bodyYaw = camera.yaw;
  }
  String? heldId, contextId;
  bool heldBookOpen = false;
  CafeUseFrame? _use;
  Completer<bool>? _useDone;
  CafeCamera? _dropFrom, _dropToward;
  double? _stoneTurnFrom, _stoneTurnTo;
  int useRequest = 0;
  bool get using => _useDone != null;
  CafeUseFrame? get useFrame =>
      _use ??
      (heldId == null
          ? null
          : CafeUseFrame(
              heldId!,
              CafeUseKind.hold,
              held: true,
              open: heldBookOpen,
            ));
  void inspect(String? id) {
    contextId = id;
    notifyListeners();
  }

  Future<bool> performUse(String id, CafeUseKind kind, {CafeTea? tea}) {
    if (using || travelling || !world.objects.containsKey(id)) {
      return Future.value(false);
    }
    if (kind == CafeUseKind.putDown && !atWindowDesk) {
      final delta =
          world.objects[id]!.pivot +
          const CafePoint(0, .06, 0) -
          camera.position;
      _dropFrom = camera;
      _dropToward = CafeCamera(
        position: camera.position,
        yaw: math.atan2(delta.x, -delta.z),
        pitch: math
            .atan2(delta.y, math.sqrt(delta.x * delta.x + delta.z * delta.z))
            .clamp(-.72, .65),
      );
    }
    if (kind == CafeUseKind.stackStone) {
      if (id != CafeWorld.stoneStackId ||
          space.stackedStones == CafeSpace.stoneStackLimit ||
          resting ||
          seat != null) {
        return Future.value(false);
      }
      final tray = world.objects[id]!;
      final direction = tray.pivot - camera.position;
      final yaw = math.atan2(direction.x, -direction.z);
      _stoneTurnFrom = bodyYaw;
      _stoneTurnTo = yaw;
      _dropFrom = camera;
      _dropToward = CafeCamera(
        position: camera.position,
        yaw: yaw - .63,
        pitch: -.38,
      );
    }
    final done = _useDone = Completer<bool>();
    _use = CafeUseFrame(
      id,
      kind,
      held: heldId == id,
      open: heldBookOpen,
      tea: tea,
    );
    contextId = id;
    useRequest++;
    notifyListeners();
    return done.future;
  }

  void advanceUse(double progress) {
    final frame = _use;
    if (frame == null || !progress.isFinite) return;
    if (_dropFrom != null && _dropToward != null) {
      final start = _stoneTurnFrom, end = _stoneTurnTo;
      final t = start == null
          ? progress.clamp(0.0, 1.0)
          : CafeBody.ease(progress / .24);
      camera = CafeCamera.interpolate(_dropFrom!, _dropToward!, t);
      if (start != null && end != null) {
        final turn = (end - start + math.pi) % (2 * math.pi) - math.pi;
        bodyYaw = start + turn * t;
      } else {
        bodyYaw = camera.yaw;
      }
    }
    _use = CafeUseFrame(
      frame.id,
      frame.kind,
      progress: progress.clamp(0, 1),
      held: frame.held,
      open: frame.open,
      tea: frame.tea,
    );
    notifyListeners();
  }

  void finishUse() {
    final frame = _use, done = _useDone;
    if (frame == null || done == null) return;
    if (frame.kind == CafeUseKind.pickUp) {
      heldId = frame.id;
      heldBookOpen = false;
    }
    if (frame.kind == CafeUseKind.putDown) {
      heldId = null;
      heldBookOpen = false;
      contextId = null;
    }
    if (frame.held && frame.kind == CafeUseKind.open) heldBookOpen = true;
    if (frame.held && frame.kind == CafeUseKind.close) heldBookOpen = false;
    _use = null;
    _dropFrom = null;
    _dropToward = null;
    _stoneTurnFrom = _stoneTurnTo = null;
    _useDone = null;
    done.complete(true);
    notifyListeners();
  }

  void cancelUse() {
    final done = _useDone;
    _useDone = null;
    _dropFrom = null;
    _dropToward = null;
    _stoneTurnFrom = _stoneTurnTo = null;
    _use = null;
    heldId = null;
    heldBookOpen = false;
    contextId = null;
    if (done != null && !done.isCompleted) done.complete(false);
    notifyListeners();
  }

  @override
  void dispose() {
    _travelDone?.complete(false);
    _travelDone = null;
    final done = _useDone;
    _useDone = null;
    if (done != null && !done.isCompleted) done.complete(false);
    super.dispose();
  }

  Completer<bool>? _travelDone;
  Future<bool> get travelFinished =>
      _travelDone?.future ?? Future.value(!travelling);
  Future<void> roomReady = Future<void>.value();
  double walkSpeed = 0, _gait = 0;
  double _gaitLength = CafeBody.gaitLength;
  CafePoint _walkVelocity = const CafePoint(0, 0, 0);
  CafePoint get walkVelocity => _walkVelocity;
  double get targetWalkSpeed =>
      strolling ? CafeBody.strollSpeed : CafeBody.walkSpeed;
  double settleFrom = 0, settleProgress = 1;
  int settleRequest = 0;
  static const _stepBlendSeconds = .22;
  CafeStepPair? _transitionSteps, _restSteps;
  ({CafeFootContact? left, CafeFootContact? right}) _contacts = (
    left: null,
    right: null,
  );

  double _stepBlendTime = _stepBlendSeconds;
  double get _stepBlend => CafeBody.ease(_stepBlendTime / _stepBlendSeconds);
  bool _settlingFromStick = false;
  bool get settling => settleProgress < 1;
  double get visualStride =>
      settling ? settleFrom * (1 - CafeBody.ease(settleProgress)) : _gait;
  void advanceSettle(double p) {
    if (!settling || !p.isFinite) return;
    final previous = settleProgress;
    settleProgress = p.clamp(0.0, 1.0);
    // The feet settle in place. Do not drag the view back towards a torso
    // that was still catching up when the thumb lifted.
    if (!_settlingFromStick) _trackBody((settleProgress - previous) * .52);
    if (settleProgress >= 1) {
      _restSteps = avatar.skeleton.steps;
      settleFrom = 0;
      _transitionSteps = null;
      _turnDirection = 0;
      _turnPhase = 1;
    }
    notifyListeners();
  }

  void _haltMotion({bool smooth = false}) {
    if (smooth && (settling || (_restSteps != null && _gait == 0))) return;
    final before = visualStride;
    final recover = smooth && (before > .001 || _transitionSteps != null);
    _transitionSteps = recover ? avatar.skeleton.steps : null;
    _restSteps = null;
    _contacts = (left: null, right: null);
    _stepBlendTime = _stepBlendSeconds;
    walkSpeed = 0;
    _walkVelocity = const CafePoint(0, 0, 0);
    _gait = 0;
    _gaitLength = CafeBody.gaitLength;
    settleFrom = recover ? before : 0;
    settleProgress = recover ? 0 : 1;
    _settlingFromStick = recover && steering;
    if (recover) settleRequest++;
    if (!recover) {
      _turnDirection = 0;
      _turnPhase = 1;
    }
  }

  double bodyYaw = 0, walkPhase = 0;
  int _yardFootfall = 0;
  int get yardFootfall => _yardFootfall;
  int _turnDirection = 0;
  double _turnPhase = 1;
  CafeAvatar? _avatar;
  CafeCamera get actorCamera =>
      CafeCamera(position: camera.position, yaw: bodyYaw, pitch: camera.pitch);
  CafeCamera? _viewSource, _view;
  double _travelLookYaw = 0, _travelLookPitch = 0;
  CafeWorld? _viewWorld;
  double _viewHands = -1;
  double? _viewBodyYaw, _followYaw;
  bool _manualOrbit = false, _viewManualOrbit = false;
  // A horizontal drag takes ownership of the orbit until the stick is
  // released. Keep the movement basis independent of the rotating view.
  bool _lookingWhileSteering = false;

  void _trackBody(double dt) {
    if (dt <= 0) return;
    final previous = _followYaw ?? bodyYaw;
    final difference = (bodyYaw - previous + math.pi) % (2 * math.pi) - math.pi;
    final step = (difference * (1 - math.exp(-8 * dt))).clamp(-4 * dt, 4 * dt);
    _followYaw = previous + step;
  }

  double? _steeringYaw;
  bool get steering => _steeringYaw != null;
  CafeCamera? _viewBench;
  bool _viewDeskTransfer = false;
  final bool focusWindowDesk, reducedDetail, writingDesk, selectingDeskPen;
  final bool preparingDeskTea;
  bool deskBookmark;
  int deskCover, deskPaper;
  bool get firstPerson => seat != null;
  // Use the seated eye as the world-space reference for moving desk props.
  bool get usesActorForProps => !firstPerson || (atWindowDesk && writingDesk);

  List<CafeFace> visibleAvatarFaces({bool compact = false}) => firstPerson
      ? const []
      : compact
      ? avatar.walkingFaces
      : avatar.faces;

  Object? _seatedCameraKey;
  CafeCamera? _seatedCameraValue;

  CafePoint get _deskEye {
    final eye = actorCamera;
    final forward = CafePoint(math.sin(eye.yaw), 0, -math.cos(eye.yaw));
    // Keep the eye over the seated pelvis, with only a small forward lean.
    // Moving the camera over the notebook cuts off the tea set at the edge
    // of a portrait screen.
    return CafePoint(eye.position.x, 1.32, eye.position.z) + forward * .06;
  }

  CafeCamera _gazeAt(CafePoint position, CafePoint target, double lens) {
    final d = target - position;
    return CafeCamera(
      position: position,
      yaw: math.atan2(d.x, -d.z),
      pitch: math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)),
      lens: lens,
    );
  }

  CafeCamera get _seatedCamera {
    final eye = actorCamera;
    final notebook = world.targetDesk(CafeSeat.window);
    final cup = world.objects[CafeDeskTea.cupId]?.pivot ?? notebook;
    final center = CafePoint.lerp(notebook, cup, .24);
    final turn = ((camera.yaw - bodyYaw + math.pi) % (math.pi * 2) - math.pi)
        .clamp(-.95, .95);
    final chair = world.seatedCamera(CafeSeat.window, chairId: activeChairId);
    final key = (
      eye.position.x,
      eye.position.z,
      eye.yaw,
      center.x,
      center.z,
      turn,
      camera.pitch,
      chair.pitch,
    );
    if (_seatedCameraKey == key) return _seatedCameraValue!;
    _seatedCameraKey = key;
    final forward = CafePoint(math.sin(eye.yaw), 0, -math.cos(eye.yaw));
    final base = _gazeAt(_deskEye, center + const CafePoint(0, .22, 0), .375);
    final closeDesk = world.compactWritingDesk;
    return _seatedCameraValue = CafeCamera(
      position:
          base.position +
          forward * (closeDesk ? .14 : .08) +
          const CafePoint(0, -.10, 0),
      yaw: base.yaw + turn - (closeDesk ? .075 : 0),
      pitch: ((closeDesk ? -.60 : -.55) + camera.pitch - chair.pitch).clamp(
        -.72,
        .35,
      ),
      lens: closeDesk ? .33 : .35,
    );
  }

  bool get atWindowDesk => focusWindowDesk && seat == CafeSeat.window;

  CafeCamera? _deskSource, _deskView;

  CafeCamera get _windowDeskCamera {
    if (identical(_deskSource, camera)) return _deskView!;
    final chair = world.seatedCamera(CafeSeat.window, chairId: activeChairId);
    // Lean toward the paper without moving the avatar or its walking origin.
    final forward = CafePoint(math.sin(chair.yaw), 0, -math.cos(chair.yaw));
    final notebook = world.targetDesk(CafeSeat.window);
    final lean = ((notebook - chair.position).dot(forward) - .21).clamp(
      0.0,
      world.compactWritingDesk ? .52 : .48,
    );
    final position =
        camera.position + forward * lean + const CafePoint(0, .13, 0);
    final toNotebook = notebook - position;
    final heading = math.atan2(toNotebook.x, -toNotebook.z);
    final correction =
        (heading - chair.yaw + math.pi) % (2 * math.pi) - math.pi;
    _deskSource = camera;
    return _deskView = CafeCamera(
      position: position,
      yaw: camera.yaw + correction.clamp(-.48, .48),
      pitch:
          (camera.pitch - chair.pitch - (world.compactWritingDesk ? .53 : .645))
              .clamp(-1.10, .55),
      lens: world.compactWritingDesk ? .50 : .63,
    );
  }

  late final _penPickerCamera = _penHolderCloseUp();

  CafeCamera _penHolderCloseUp() {
    final holder = world.objects[CafeWorld.penTrayId]!;
    final yaw = -math.pi / 2 + holder.yaw;
    final forward = CafePoint(math.sin(yaw), 0, -math.cos(yaw));
    const distance = .245, rise = .205;
    return CafeCamera(
      position:
          holder.pivot -
          forward * distance +
          const CafePoint(0, .115 + rise, 0),
      yaw: yaw,
      pitch: -math.atan2(rise, distance),
      lens: 1.04,
    );
  }

  late final CafeCamera _teaPreparationCamera = _teaCloseUp();

  CafeCamera _teaCloseUp() {
    final items = [
      for (final id in [
        CafeDeskTea.kettleId,
        CafeDeskTea.potId,
        CafeDeskTea.cupId,
        CafeDeskTea.wasteId,
        CafeDeskTea.leafDishId,
      ])
        world.objects[id]!.pivot,
    ];
    final center = items.reduce((a, b) => a + b) * (1 / items.length);
    final eye = _deskEye;
    final towardTray = CafePoint(
      center.x - eye.x,
      0,
      center.z - eye.z,
    ).normalized;
    final leaningEye = eye + towardTray * .20 + const CafePoint(0, .08, 0);
    return _gazeAt(leaningEye, center + const CafePoint(0, .040, .015), .80);
  }

  CafeCamera get teaRestCamera {
    final notebook = world.targetDesk(CafeSeat.window);
    final cup = world.objects[CafeDeskTea.cupId]?.pivot ?? notebook;
    final focus = CafePoint.lerp(notebook, cup, .55);
    return _gazeAt(_deskEye, focus + const CafePoint(0, .30, 0), .69);
  }

  CafeCamera _teaActionCamera(CafeUseFrame? frame) {
    final close = _teaPreparationCamera;
    if (frame == null) return close;
    final p = frame.progress;
    final focus = world.teaActionFocus(frame, actorCamera);
    if (focus != null) {
      final detail = _gazeAt(close.position, focus, close.lens * 1.04);
      final blend =
          CafeBody.ease(p / .23) * (1 - CafeBody.ease((p - .77) / .23));
      return CafeCamera.interpolate(close, detail, blend);
    }
    if (frame.kind != CafeUseKind.sipDeskTea) return close;
    final glance =
        CafeBody.ease((p - .14) / .24) * (1 - CafeBody.ease((p - .74) / .22));
    final cup = world.teaSipDisplayPoint(actorCamera, frame);
    final sipGaze = _gazeAt(_deskEye, cup + const CafePoint(0, .06, 0), .70);
    return CafeCamera.interpolate(close, sipGaze, glance);
  }

  CafeCamera get viewCamera {
    if (preparingDeskTea && writingDesk) return _teaActionCamera(useFrame);
    if (selectingDeskPen) {
      final frame = useFrame;
      if (!writingDesk || frame == null) return _penPickerCamera;
      final progress = switch (frame.kind) {
        CafeUseKind.pickUp => frame.progress,
        CafeUseKind.putDown => 1 - frame.progress,
        _ => 1.0,
      };
      final raised = CafeBody.ease((progress - .02) / .41);
      final blend = CafeBody.ease((progress - .40) / .44);
      final holder = world.objects[CafeWorld.penTrayId]!;
      // Follow the vertical extraction before looking over the lifted pen.
      // Leave the lower part of the portrait viewport for the trial paper.
      final close = _gazeAt(
        _penPickerCamera.position + CafePoint(0, .025 * raised, 0),
        holder.pivot + CafePoint(0, .115 + .105 * raised, 0),
        _penPickerCamera.lens - .20 * raised,
      );
      final penView = _gazeAt(
        _deskEye,
        world.deskPenDisplayPoint(actorCamera) - const CafePoint(0, .095, 0),
        1.05,
      );
      return CafeCamera.interpolate(close, penView, blend);
    }
    if (preparingDeskTea) return _teaPreparationCamera;
    if (atWindowDesk) return writingDesk ? _seatedCamera : _windowDeskCamera;
    if (firstPerson) return camera;
    final room = world;
    final heading = _followYaw ?? bodyYaw;
    final manualOrbit = _manualOrbit && !travelling && !resting;
    final frame = useFrame;
    final hands = frame == null
        ? 0.0
        : frame.kind == CafeUseKind.pickUp
        ? frame.progress
        : frame.kind == CafeUseKind.putDown
        ? 1 - frame.progress
        : frame.held
        ? 1.0
        : 0.0;
    final bench = CafeBody.seated(camera) > 0 ? _benchPose : null;
    final deskTransfer = arrival?.seat != null || _departure?.seat != null;
    if (!identical(_viewSource, camera) ||
        !identical(_viewWorld, room) ||
        _viewHands != hands ||
        _viewBodyYaw != heading ||
        _viewManualOrbit != manualOrbit ||
        _viewBench != bench ||
        _viewDeskTransfer != deskTransfer) {
      _viewSource = camera;
      _viewWorld = room;
      _viewHands = hands;
      _viewBodyYaw = heading;
      _viewManualOrbit = manualOrbit;
      _viewBench = bench;
      _viewDeskTransfer = deskTransfer;
      _view = cafeChaseCamera(
        camera,
        room,
        hands: hands,
        bench: bench,
        deskTransfer: deskTransfer,
        bodyYaw: heading,
        manualOrbit: manualOrbit,
      );
    }
    return _view!;
  }

  CafeAvatar get avatar {
    final eye = actorCamera;
    final turn = CafeRecordedMotion.turn(_turnDirection, _turnPhase);
    final previous = _avatar;
    final frame = useFrame;
    final atDesk = (seat ?? arrival?.seat ?? _departure?.seat) != null;
    final onBench = _benchPose != null;
    final meditation =
        inCourtyard &&
            (meditating ||
                arrival == CafeTarget.meditation ||
                _departure == CafeTarget.meditation)
        ? ((1.62 - eye.position.y) / .84).clamp(0.0, 1.0)
        : 0.0;
    if (previous != null &&
        previous.character == space.character &&
        previous.eye.position.x == eye.position.x &&
        previous.eye.position.y == eye.position.y &&
        previous.eye.position.z == eye.position.z &&
        (frame == null || previous.eye.pitch == eye.pitch) &&
        previous.yaw == eye.yaw &&
        previous.object == world.objects[frame?.id] &&
        previous.phase == walkPhase &&
        previous.stride == visualStride &&
        previous.gaitLength == _gaitLength &&
        previous.settleFrom == settleFrom &&
        previous.settleProgress == settleProgress &&
        previous.transitionSteps == _transitionSteps &&
        previous.restSteps == _restSteps &&
        previous.contacts == _contacts &&
        previous.stepBlend == _stepBlend &&
        previous.turn == turn &&
        previous.barefoot == barefoot &&
        previous.meditation == meditation &&
        previous.atDesk == atDesk &&
        previous.onBench == onBench &&
        previous.use?.id == frame?.id &&
        previous.use?.kind == frame?.kind &&
        previous.use?.progress == frame?.progress &&
        previous.use?.held == frame?.held &&
        previous.use?.open == frame?.open) {
      return previous;
    }
    final object = world.objects[frame?.id];
    return _avatar = CafeAvatar(
      character: space.character,
      eye: eye,
      yaw: eye.yaw,
      phase: walkPhase,
      stride: visualStride,
      gaitLength: _gaitLength,
      settleFrom: settleFrom,
      settleProgress: settleProgress,
      transitionSteps: _transitionSteps,
      restSteps: _restSteps,
      contacts: _contacts,
      stepBlend: _stepBlend,
      turn: turn,
      use: frame,
      barefoot: barefoot,
      meditation: meditation,
      atDesk: atDesk,
      onBench: onBench,
      object: object,
      stoneInHand: frame != null && object?.type == CafeItemType.stoneStack
          ? world.stoneInHand(frame, object!)
          : null,
    );
  }

  CafeSeat? _pendingSeat;
  String? activeChairId, _pendingChairId;
  CafeTarget? _departure;
  void _crossDoor() {
    final source = world;
    final turn = source.linkedYawOffset;
    CafeFootContact? convert(CafeFootContact? contact) => contact == null
        ? null
        : (point: source.linkedPoint(contact.point), yaw: contact.yaw + turn);
    _contacts = (
      left: convert(_contacts.left),
      right: convert(_contacts.right),
    );
    camera = source.linkedCamera(camera);
    _followYaw = (_followYaw ?? bodyYaw) + turn;
    bodyYaw += turn;
    if (_steeringYaw case final heading?) _steeringYaw = heading + turn;
    inCourtyard = !inCourtyard;
    if (!inCourtyard) barefoot = false;
  }

  void advanceCamera(
    CafeCamera value, {
    required double dt,
    required bool walking,
    bool paced = false,
    bool transferred = false,
    double? edgeFacing,
  }) {
    if (!value.isFinite || !dt.isFinite || dt <= 0) return;
    if (!walking && (_gait > .001 || _transitionSteps != null)) {
      _haltMotion(smooth: true);
    } else if (walking && (settling || _restSteps != null)) {
      // New input takes effect immediately; resume from the displayed feet.
      _transitionSteps = avatar.skeleton.steps;
      _restSteps = null;
      _stepBlendTime = 0;
      _gait = visualStride;
      settleFrom = 0;
      settleProgress = 1;
    }
    if (walking && _stepBlendTime < _stepBlendSeconds) {
      _stepBlendTime = math.min(_stepBlendSeconds, _stepBlendTime + dt);
      if (_stepBlendTime == _stepBlendSeconds) _transitionSteps = null;
    }
    final fromYard = arrival == CafeTarget.cafeReturn;
    final crosses = fromYard || arrival == CafeTarget.courtyard;
    var sample = value;
    if (crosses) {
      final source = fromYard ? _cafe.linkedWorld : _cafe;
      if (inCourtyard == fromYard && source.doorDistance(value.position) > 0) {
        _crossDoor();
        transferred = true;
      }
      if (inCourtyard != fromYard) sample = source.linkedCamera(value);
    }
    _followYaw ??= bodyYaw;
    final delta = sample.position - camera.position;
    camera = travelling
        ? sample.look(_travelLookYaw, _travelLookPitch)
        : sample;
    final horizontalDelta = CafePoint(delta.x, 0, delta.z);
    final horizontal = horizontalDelta.length;
    walkSpeed = walking ? horizontal / dt : 0;
    _walkVelocity = walking
        ? horizontalDelta * (1 / dt)
        : const CafePoint(0, 0, 0);
    final target = (walkSpeed / targetWalkSpeed).clamp(0.0, 1.0);
    final previousCycle = walkPhase / (2 * math.pi);
    if (walking && horizontal > .00001) {
      final targetYaw = sample.chairTransfer && arrival?.seat != null
          ? sample.yaw
          : edgeFacing ?? math.atan2(delta.x, -delta.z);
      final turn = (targetYaw - bodyYaw + math.pi) % (2 * math.pi) - math.pi;
      // Short turning steps bring the body around during the speed ramp.
      final atLowSpeed = 1 - target;
      final direct = steering && !travelling;
      final response = 1 - math.exp(-dt * (direct ? 13 : 7 + 8 * atLowSpeed));
      final maximumTurn = dt * (direct ? 7.5 : 4 + 4 * atLowSpeed);
      bodyYaw += (turn * response).clamp(-maximumTurn, maximumTurn);
      // Steer the observer towards the path, independently of the gait.
      // Never feed the resulting heading back into a held stick.
      if (direct && !transferred && !_lookingWhileSteering) {
        final angle =
            (targetYaw - camera.yaw + math.pi) % (2 * math.pi) - math.pi;
        final lead = (angle * (1 - math.exp(-dt * 17))).clamp(
          -9.5 * dt,
          9.5 * dt,
        );
        camera = camera.look(-lead, 0);
        _followYaw = camera.yaw;
      }
      // Play the appropriate recorded shoulder and weight shift over the
      // navigation turn. It does not drive the character around a fixed arc.
      if (_turnPhase >= 1) {
        final direction = turn.abs() > .36 ? turn.sign.toInt() : 0;
        if (direction != 0 && direction != _turnDirection) _turnPhase = 0;
        _turnDirection = direction;
      }
      _turnPhase = math.min(1, _turnPhase + dt / .72);
      final halfCycleBefore = (walkPhase / math.pi).floor();
      _gaitLength = paced
          ? CafeBody.destinationGaitLength(walkSpeed)
          : CafeBody.gaitLength;
      walkPhase += horizontal * 2 * math.pi / _gaitLength;
      // Each half cycle plants one heel in CafeSkeleton. Skip the stone path
      // crossing and the walk from elsewhere in the yard to the clay loop.
      if (strolling &&
          inCourtyard &&
          (walkPhase / math.pi).floor() != halfCycleBefore &&
          CafeYard.distanceToTrail(camera.position) < .65 &&
          CafeYard.distanceToStone(camera.position) >= .675) {
        _yardFootfall++;
      }
    }
    if (!walking &&
        delta.y <= 0 &&
        (sample.chairTransfer || _pendingSeat != null || !settling) &&
        (arrival != null || _departure != null)) {
      final turn = (sample.yaw - bodyYaw + math.pi) % (2 * math.pi) - math.pi;
      bodyYaw += turn * (dt * 6).clamp(0, 1);
    }
    if (walking) {
      _gait += (target - _gait) * (1 - math.exp(-dt * 10));
      final cycle = walkPhase / (2 * math.pi);
      bool struck(double offset) =>
          (cycle + offset).floor() != (previousCycle + offset).floor();
      _contacts = (
        left: struck(.5) ? null : _contacts.left,
        right: struck(0) ? null : _contacts.right,
      );
      CafeFootContact? contact(double side, CafeFootContact? last) {
        final phase = (cycle + (side < 0 ? .5 : 0)) % 1;
        if (phase > CafeRecordedMotion.stanceEnd(side)) return last;
        return last ??
            (point: avatar.skeleton.groundContact(side), yaw: bodyYaw);
      }

      _contacts = (
        left: contact(-1, _contacts.left),
        right: contact(1, _contacts.right),
      );
    }
    // Transfer frames only change coordinate systems. A guided journey
    // still follows the body, with its slower cinematic easing.
    if (!transferred && !steering) _trackBody(dt);
    notifyListeners();
  }

  CafeWorld _cafe;
  CafeWorld get _courtyard => _cafe.linkedWorld;
  CafeSpace _space;
  CafeSpace get space => _space;

  void chooseCharacter(CafeCharacter character) {
    if (space.character == character) return;
    // Appearance uses the existing skeleton and does not invalidate the room.
    _space = space.copy(character: character);
    notifyListeners();
  }

  bool inCourtyard;
  bool resting = false, teaFilled = false;
  bool barefoot = false, strolling = false;
  CafeTarget? restingTarget;
  CafeTarget get _restTarget => restingTarget ?? CafeTarget.bench;
  bool get meditating => resting && _restTarget == CafeTarget.meditation;
  CafeCamera? get _benchPose {
    if (resting) return _benchFor(_restTarget);
    final leaving = _benchFor(_departure);
    if (leaving != null && (camera.position - leaving.position).length < .66) {
      return leaving;
    }
    return _benchFor(arrival);
  }

  static CafeCamera? _benchFor(CafeTarget? target) => switch (target) {
    CafeTarget.bench => CafeCamera.gardenRest,
    CafeTarget.trailRest => CafeCamera.trailRest,
    _ => null,
  };
  // A short backwards weight transfer from clear ground, with the feet
  // on the front side of the bench throughout.
  static CafeCamera _benchTransfer(CafeCamera bench) => CafeCamera(
    position:
        CafePoint(bench.position.x, 1.62, bench.position.z) +
        CafePoint(math.sin(bench.yaw), 0, -math.cos(bench.yaw)) * .49,
    yaw: bench.yaw,
    pitch: bench.pitch,
    chairTransfer: true,
  );
  void toggleBarefoot() {
    if (!inCourtyard || travelling || using || heldId != null) return;
    barefoot = !barefoot;
    notifyListeners();
  }

  double effectTime = 0;
  double? bellAt, teaAt;
  String? applySpace(
    CafeSpace next, {
    bool validate = true,
    bool preserveCamera = false,
  }) {
    return _applySpace(
      next,
      deskInk: world.deskInk,
      validate: validate,
      preserveCamera: preserveCamera,
    );
  }

  void changeDeskBookmark(bool value) {
    if (deskBookmark == value) return;
    deskBookmark = value;
    _applySpace(
      space,
      deskInk: world.deskInk,
      validate: false,
      preserveCamera: true,
    );
  }

  int? recentBookIndex;

  void changeRecentBook(int index) {
    if (recentBookIndex == index) return;
    recentBookIndex = index;
    _applySpace(
      space,
      deskInk: world.deskInk,
      validate: false,
      preserveCamera: true,
      preserveChaseView: true,
    );
  }

  void changeDeskInk(int index) {
    _applySpace(space, deskInk: index, validate: false, preserveCamera: true);
  }

  void changeDeskAppearance(int cover, int paper, int ink) {
    if (deskCover == cover && deskPaper == paper && world.deskInk == ink) {
      return;
    }
    deskCover = cover;
    deskPaper = paper;
    _applySpace(space, deskInk: ink, validate: false, preserveCamera: true);
  }

  void updateSeason(CafeSeason season) {
    if (_cafe.season == season || travelling || using) return;
    _applySpace(
      space,
      deskInk: world.deskInk,
      validate: false,
      preserveCamera: true,
      season: season,
    );
  }

  void markGardenWatered(String id) {
    if (!inCourtyard ||
        world.objects[id]?.type != CafeItemType.plant ||
        space.uses[id] == true) {
      return;
    }
    _space = space.withUse(id, true);
    notifyListeners();
  }

  void useModels(CafeModels models) {
    if (identical(_cafe.models, models)) return;
    _applySpace(
      _space,
      deskInk: _cafe.deskInk,
      validate: false,
      preserveCamera: true,
      preserveChaseView: true,
      models: models,
    );
  }

  String? _applySpace(
    CafeSpace next, {
    required int deskInk,
    required bool validate,
    bool preserveCamera = false,
    CafeSeason? season,
    bool preserveChaseView = false,
    CafeModels? models,
  }) {
    final previousWorld = world;
    final cafe = CafeWorld(
      space: next,
      deskBookmark: deskBookmark,
      writingDesk: writingDesk,
      deskInk: deskInk,
      deskCover: deskCover,
      deskPaper: deskPaper,
      reducedDetail: reducedDetail,
      season: season ?? _cafe.season,
      dailyBookIndex: _cafe.dailyBookIndex,
      recentBookIndex: recentBookIndex,
      models: models ?? _cafe.models,
    );
    final error = validate
        ? cafe.validateLayout() ?? cafe.linkedWorld.validateLayout()
        : null;
    if (error != null) return error;
    _cafe = cafe;
    _space = next;
    teaFilled = next.gardenTea;
    if (seat != null && !preserveCamera) {
      camera = world.seatedCamera(seat!, chairId: activeChairId);
      bodyYaw = camera.yaw;
    }
    if (seat == null && !resting && !world.canStand(camera.position)) {
      final entry = inCourtyard
          ? CafeCamera.courtyardEntrance
          : CafeCamera.entrance;
      camera = preserveCamera
          ? CafeCamera(
              position: entry.position,
              yaw: camera.yaw,
              pitch: camera.pitch,
            )
          : entry;
      if (!preserveCamera) bodyYaw = camera.yaw;
    }
    if (preserveChaseView && identical(_viewWorld, previousWorld)) {
      // Only the book covers change, so camera obstacles and the seated view
      // have the same geometry as before.
      _viewWorld = world;
    }
    notifyListeners();
    return null;
  }

  void ring() {
    bellAt = effectTime;
    notifyListeners();
  }

  void pourTea() {
    teaFilled = true;
    teaAt = effectTime;
    notifyListeners();
  }

  CafeTarget? arrival;
  CafeWorld get world => inCourtyard ? _courtyard : _cafe;
  CafeSeat? seat;
  CafeCamera camera;
  CafeCamera? destination;
  List<CafeCamera> journey = [];
  int request = 0;
  bool travelling = false;

  CafeCamera _facing(CafePoint p, CafePoint target, {double pitch = -.10}) =>
      CafeCamera(
        position: p,
        yaw: math.atan2(target.x - p.x, p.z - target.z),
        pitch: pitch,
      );

  CafePoint? _chairRecovery;
  String? get _currentChair {
    final selected = seat;
    return activeChairId ??
        (selected == null ? null : world.defaultChairId(selected));
  }

  CafePoint get _origin {
    if (resting) return world.targetApproach(_restTarget);
    if (seat != null) {
      final chair = _currentChair;
      return chair == null
          ? world.targetApproach(CafeTarget.forSeat(seat!))
          : world.chairApproach(chair);
    }
    if (!world.canStand(camera.position)) {
      if (_chairRecovery case final recovery?) return recovery;
      if (_departure case final departure?) {
        return world.targetApproach(departure);
      }
    }
    return camera.position;
  }

  List<CafeCamera> _seatExit() {
    if ((resting ? _benchFor(_restTarget) : null) case final bench?) {
      return [_benchTransfer(bench)];
    }
    final chair = _currentChair;
    if (chair == null) return [];
    final steps = world.chairAccess(chair).firstOrNull;
    if (steps == null) return [];
    final yaw = world.objects[chair]!.yaw;
    return [
      CafeCamera(
        position: steps.last,
        yaw: yaw,
        pitch: -.10,
        chairTransfer: true,
      ),
      for (final p in steps.reversed.skip(1))
        CafeCamera(position: p, yaw: yaw, pitch: -.10),
    ];
  }

  bool visitChair(String id, {bool viaWalkways = false}) {
    final chair = world.objects[id];
    if (chair?.type != CafeItemType.chair || chair?.seat == null) return false;
    return visit(
      CafeTarget.forSeat(chair!.seat!),
      chairId: id,
      viaWalkways: viaWalkways,
    );
  }

  bool visit(CafeTarget target, {String? chairId, bool viaWalkways = false}) {
    if (using || heldId != null || target.inCourtyard != inCourtyard) {
      return false;
    }
    if (target.seat case final seat?) {
      target = CafeTarget.forSeat(seat.availableSeat);
    }
    final next = target.seat;
    final chair = chairId ?? (next == null ? null : world.defaultChairId(next));
    final exit = _seatExit();
    final origin = exit.lastOrNull?.position ?? _origin;
    final bench = _benchFor(target);
    final transfer = bench == null ? null : _benchTransfer(bench);
    final approach = transfer?.position ?? world.targetApproach(target);
    List<CafePoint> path;
    List<CafePoint> entry = [];
    if (chair == null) {
      path = world.path(origin, approach, viaWalkways: viaWalkways);
    } else {
      path = [];
      final lanes = world.chairAccess(chair).toList()
        ..sort(
          (a, b) =>
              (a.first - origin).length.compareTo((b.first - origin).length),
        );
      for (final lane in lanes) {
        path = world.path(origin, lane.first, viaWalkways: viaWalkways);
        if (path.isNotEmpty) {
          entry = lane;
          break;
        }
      }
    }
    if (path.isEmpty) return false;
    if (exit.isEmpty &&
        (_currentChair != null ||
            (_chairRecovery != null && !world.canStand(camera.position)))) {
      // A saved chair can be surrounded by furniture. Resume at the nearest
      // clear approach without animating a move through the obstruction.
      camera = _facing(origin, world.targetAnchor(target));
    }
    _chairRecovery =
        transfer?.position ?? entry.firstOrNull ?? exit.lastOrNull?.position;
    _departure = resting
        ? _restTarget
        : seat == null
        ? _departure
        : CafeTarget.forSeat(seat!);
    arrival = target;
    strolling = false;
    resting = false;
    final gaze = world.targetAnchor(target);
    final sitting = next == null
        ? null
        : world.seatedCamera(next, chairId: chair);
    journey = [
      ...exit,
      if (seat != null && exit.isEmpty) _facing(origin, gaze),
      for (final p in path) _facing(p, gaze),
      if (sitting != null)
        for (final p in entry.skip(1))
          CafeCamera(
            position: p,
            yaw: sitting.yaw,
            pitch: -.10,
            chairTransfer: p == entry.last,
          ),
      if (sitting != null)
        CafeCamera(
          position: sitting.position,
          yaw: sitting.yaw,
          pitch: sitting.pitch,
          chairTransfer: entry.isNotEmpty,
        ),
      if (bench != null) ...[
        transfer!,
        CafeCamera(
          position: bench.position,
          yaw: bench.yaw,
          pitch: bench.pitch,
          chairTransfer: true,
        ),
      ],
      if (target == CafeTarget.meditation) CafeCamera.meditation,
      if (target == CafeTarget.pond) _facing(approach, gaze, pitch: -.55),
      if (target == CafeTarget.courtyard)
        world.linkedWorld.linkedCamera(CafeCamera.courtyardEntrance),
      if (target == CafeTarget.cafeReturn)
        world.linkedWorld.linkedCamera(_cafeEntry),
    ];
    _pendingSeat = next;
    _pendingChairId = chair;
    activeChairId = null;
    seat = null;
    _begin();
    return true;
  }

  void sit(CafeSeat value) => visit(CafeTarget.forSeat(value));

  void stand() {
    if (using || heldId != null) return;
    final selected = seat;
    if (selected == null && !resting) return;
    final exit = _seatExit();
    final p = exit.lastOrNull?.position ?? _origin;
    if (_currentChair != null && exit.isEmpty) {
      camera = CafeCamera(position: p, yaw: camera.yaw, pitch: -.10);
    }
    _chairRecovery = exit.lastOrNull?.position;
    _departure = selected == null ? _restTarget : CafeTarget.forSeat(selected);
    resting = false;
    strolling = false;
    arrival = null;
    _pendingSeat = null;
    _pendingChairId = null;
    activeChairId = null;
    seat = null;
    journey = exit.isEmpty
        ? [CafeCamera(position: p, yaw: camera.yaw, pitch: -.10)]
        : exit;
    _begin();
  }

  bool walkTo(CafePoint point, {bool viaWalkways = false}) {
    if (using || heldId != null) return false;
    contextId = null;
    final exit = _seatExit();
    final origin = exit.lastOrNull?.position ?? _origin;
    final target = CafePoint(point.x, 1.62, point.z);
    final path = world.path(origin, target, viaWalkways: viaWalkways);
    if (path.isEmpty) return false;
    if (exit.isEmpty &&
        (_currentChair != null ||
            (_chairRecovery != null && !world.canStand(camera.position)))) {
      camera = CafeCamera(position: origin, yaw: camera.yaw, pitch: -.10);
    }
    _chairRecovery = exit.lastOrNull?.position ?? _chairRecovery;
    _departure = resting
        ? _restTarget
        : seat == null
        ? _departure
        : CafeTarget.forSeat(seat!);
    seat = null;
    _pendingSeat = null;
    _pendingChairId = null;
    activeChairId = null;
    resting = false;
    strolling = false;
    arrival = null;
    journey = [
      ...exit,
      if (exit.isEmpty && (origin - camera.position).length > .1)
        CafeCamera(position: origin, yaw: camera.yaw, pitch: -.10),
      for (final p in path)
        CafeCamera(
          position: p,
          yaw: camera.yaw,
          pitch: camera.pitch.clamp(-.22, .12),
        ),
    ];
    _begin();
    return true;
  }

  bool restoreCheckpoint(CafeCheckpoint checkpoint) {
    final room = checkpoint.courtyard ? _courtyard : _cafe;
    final selected = checkpoint.seat?.availableSeat;
    final rest = checkpoint.courtyard ? checkpoint.rest : null;
    final chair = checkpoint.chair;
    var preserveLook = selected == checkpoint.seat;
    CafeCamera? placed;
    if (selected != null) {
      if (CafeTarget.forSeat(selected).inCourtyard != checkpoint.courtyard) {
        return false;
      }
      final chairId = room.objects[chair]?.seat == selected
          ? chair
          : room.defaultChairId(selected);
      if (selected == CafeSeat.shared && chair != null && chair != chairId) {
        preserveLook = false;
      }
      placed = room.seatedCamera(selected, chairId: chairId);
      activeChairId = chairId;
    } else if (rest != null) {
      placed = switch (rest) {
        CafeTarget.meditation => CafeCamera.meditation,
        CafeTarget.trailRest => CafeCamera.trailRest,
        _ => CafeCamera.gardenRest,
      };
    } else if (!room.canStand(checkpoint.camera.position)) {
      return false;
    }
    final saved = checkpoint.camera;
    _followYaw = null;
    _steeringYaw = null;
    inCourtyard = checkpoint.courtyard;
    seat = selected;
    restingTarget = rest;
    resting = rest != null;
    barefoot = checkpoint.courtyard && checkpoint.barefoot;
    bodyYaw =
        _benchFor(rest)?.yaw ??
        (preserveLook ? checkpoint.bodyYaw : placed!.yaw);
    camera = _limitBenchLook(
      CafeCamera(
        position:
            placed?.position ??
            CafePoint(saved.position.x, 1.62, saved.position.z),
        yaw: preserveLook ? saved.yaw : placed!.yaw,
        pitch: preserveLook ? saved.pitch : placed!.pitch,
        lens: saved.lens,
      ),
      _benchFor(rest),
    );
    final gaze = (camera.yaw - bodyYaw + math.pi) % (2 * math.pi) - math.pi;
    _manualOrbit = gaze.abs() > .55;
    return true;
  }

  /// The next waypoint is taken from the closest segment of the trail.
  /// A visitor who paused before reaching the trail still starts at its head.
  int? get nextStrollWaypoint {
    if (!strolling) return null;
    final position = camera.position;
    var closest = .75 * .75;
    var index = 0;
    for (var i = 1; i < CafeYard.trail.length; i++) {
      final a = CafeYard.trail[i - 1], b = CafeYard.trail[i];
      final dx = b.x - a.x, dz = b.z - a.z;
      final length = dx * dx + dz * dz;
      if (length == 0) continue;
      final offset =
          (((position.x - a.x) * dx + (position.z - a.z) * dz) / length).clamp(
            0.0,
            1.0,
          );
      final x = position.x - a.x - dx * offset;
      final z = position.z - a.z - dz * offset;
      final distance = x * x + z * z;
      if (distance < closest) {
        closest = distance;
        index = i;
      }
    }
    return index;
  }

  bool startStroll({int? fromWaypoint, bool viaWalkways = false}) {
    if (!inCourtyard || using || heldId != null) return false;
    final loop = [for (final p in CafeYard.trail) CafePoint(p.x, 1.62, p.z)];
    final first = (fromWaypoint ?? 0).clamp(0, loop.length - 1);
    final exit = _seatExit();
    final origin = exit.lastOrNull?.position ?? _origin;
    final lead = world.path(origin, loop[first], viaWalkways: viaWalkways);
    if (lead.isEmpty) return false;
    for (var i = first + 1; i < loop.length; i++) {
      if (!world.clearSegment(loop[i - 1], loop[i])) return false;
    }
    final points = [...lead, ...loop.skip(first + 1)];
    if (points.length < 2) return false;
    if ((points.first - origin).length < .001) points.removeAt(0);
    _departure = resting
        ? _restTarget
        : seat == null
        ? null
        : CafeTarget.forSeat(seat!);
    if (_currentChair != null && exit.isEmpty) {
      camera = _facing(origin, loop[first]);
    }
    _chairRecovery = exit.lastOrNull?.position;
    seat = null;
    resting = false;
    activeChairId = null;
    _pendingSeat = null;
    _pendingChairId = null;
    arrival = null;
    contextId = null;
    journey = [
      ...exit,
      for (var i = 0; i < points.length; i++)
        _facing(points[i], points[math.min(i + 1, points.length - 1)]),
    ];
    // Preserve the incoming heading at the closed loop's final point.
    journey[journey.length - 1] = CafeCamera(
      position: points.last,
      yaw: journey.length >= 2
          ? journey[journey.length - 2].yaw
          : _facing(origin, points.last).yaw,
      pitch: -.10,
    );
    strolling = true;
    _begin();
    return true;
  }

  void _begin() {
    _steeringYaw = null;
    _travelLookYaw = 0;
    _travelLookPitch = 0;
    _travelDone?.complete(false);
    _travelDone = Completer<bool>();
    destination = journey.last;
    travelling = true;
    request++;
    notifyListeners();
  }

  CafeCamera get _cafeEntry => CafeCamera(
    position: _cafe.targetApproach(CafeTarget.courtyard),
    yaw: math.pi / 2,
    pitch: -.1,
  );

  void finishTravel() {
    final dx = _travelLookYaw, dy = _travelLookPitch;
    _travelLookYaw = 0;
    _travelLookPitch = 0;
    final done = _travelDone;
    _travelDone = null;
    seat = _pendingSeat;
    activeChairId = _pendingChairId;
    _pendingSeat = null;
    _pendingChairId = null;
    _haltMotion(smooth: true);
    if (arrival == CafeTarget.courtyard) {
      inCourtyard = true;
      camera = CafeCamera.courtyardEntrance.look(dx, dy);
      seat = null;
    } else if (arrival == CafeTarget.cafeReturn) {
      inCourtyard = false;
      barefoot = false;
      camera = _cafeEntry.look(dx, dy);
      seat = null;
    }
    if (seat != null) {
      camera = world.seatedCamera(seat!, chairId: activeChairId);
      bodyYaw = camera.yaw;
    } else if (arrival == CafeTarget.courtyard) {
      bodyYaw = CafeCamera.courtyardEntrance.yaw;
    } else if (arrival == CafeTarget.cafeReturn) {
      bodyYaw = _cafeEntry.yaw;
    } else if (_benchFor(arrival) case final bench?) {
      bodyYaw = bench.yaw;
      camera = _limitBenchLook(camera, bench);
    } else if (arrival == CafeTarget.meditation) {
      bodyYaw = camera.yaw + dx;
    }
    _departure = null;
    _chairRecovery = null;
    resting = const {
      CafeTarget.bench,
      CafeTarget.meditation,
      CafeTarget.trailRest,
    }.contains(arrival);
    restingTarget = resting ? arrival : null;
    strolling = false;
    arrival = null;
    travelling = false;
    destination = null;
    journey = [];
    done?.complete(true);
    notifyListeners();
  }

  static CafeCamera _limitBenchLook(CafeCamera look, CafeCamera? bench) {
    if (bench == null) return look;
    final turn = (look.yaw - bench.yaw + math.pi) % (2 * math.pi) - math.pi;
    return CafeCamera(
      position: look.position,
      yaw: bench.yaw + turn.clamp(-.55, .55),
      pitch: look.pitch,
      lens: look.lens,
    );
  }

  void lookAround(double dx, double dy) {
    if (using || !dx.isFinite || !dy.isFinite || (dx == 0 && dy == 0)) return;
    final next = _limitBenchLook(
      camera.look(dx, dy),
      resting ? _benchPose : null,
    );
    if (travelling) {
      _travelLookYaw =
          (_travelLookYaw + dx + math.pi) % (2 * math.pi) - math.pi;
      _travelLookPitch += next.pitch - camera.pitch;
    } else if (seat == null && !resting && heldId == null) {
      _manualOrbit = true;
      if (steering && dx != 0) _lookingWhileSteering = true;
    }
    camera = next;
    notifyListeners();
  }

  void look(double dx, double dy) {
    if (using || !dx.isFinite || !dy.isFinite) return;
    _travelLookYaw = 0;
    _travelLookPitch = 0;
    _travelDone?.complete(false);
    _travelDone = null;
    if (travelling &&
        !world.canStand(camera.position) &&
        (_chairRecovery != null || _departure != null)) {
      camera = CafeCamera(
        position: _chairRecovery ?? world.targetApproach(_departure!),
        yaw: camera.yaw,
        pitch: camera.pitch,
      );
    }
    if (travelling) {
      seat = null;
      activeChairId = null;
    }
    _steeringYaw = null;
    _haltMotion(smooth: true);
    strolling = false;
    _pendingSeat = null;
    _pendingChairId = null;
    _departure = null;
    _chairRecovery = null;
    destination = null;
    journey = [];
    arrival = null;
    travelling = false;
    request++;
    camera = _limitBenchLook(camera.look(dx, dy), resting ? _benchPose : null);
    notifyListeners();
  }

  void updateCamera(CafeCamera value, {bool face = true}) {
    if (!value.isFinite) return;
    _contacts = (left: null, right: null);
    camera = value;
    if (face) {
      bodyYaw = value.yaw;
      _manualOrbit = false;
      _followYaw = null;
      _steeringYaw = null;
    }
    notifyListeners();
  }

  void stopWalking({bool smooth = false}) {
    _haltMotion(smooth: smooth);
    _steeringYaw = null;
    notifyListeners();
  }

  bool freeStep(
    double sideways,
    double ahead,
    double dt, {
    bool animate = true,
  }) {
    if (using ||
        heldId != null ||
        seat != null ||
        resting ||
        !sideways.isFinite ||
        !ahead.isFinite ||
        !dt.isFinite ||
        dt <= 0) {
      return false;
    }
    // Lock the direction of a held input as the follow camera turns around
    // the avatar. A second finger controls the view independently.
    if (!steering) _lookingWhileSteering = false;
    final heading = _steeringYaw ??= viewCamera.yaw;
    final from = camera.position;
    var next = camera.moved(sideways, ahead, heading: heading);
    double? edgeFacing;
    if (!world.clearWalkingSegment(from, next.position)) {
      // Furniture and room bounds are axis-aligned in world space. Keep the
      // clear component of a diagonal input when brushing along an edge.
      final delta = next.position - from;
      final alongX = CafePoint(next.position.x, from.y, from.z);
      final alongZ = CafePoint(from.x, from.y, next.position.z);
      final xClear =
          delta.x.abs() > 1e-7 && world.clearWalkingSegment(from, alongX);
      final zClear =
          delta.z.abs() > 1e-7 && world.clearWalkingSegment(from, alongZ);
      final slide = xClear
          ? (!zClear || delta.x.abs() >= delta.z.abs() ? alongX : alongZ)
          : zClear
          ? alongZ
          : cafeWalkAroundEdge(world, from, delta);
      if (slide == null) {
        if (walkSpeed > 0) {
          _haltMotion(smooth: true);
          notifyListeners();
        }
        return false;
      }
      final motion = slide - from;
      if ((!xClear && !zClear) ||
          motion.normalized.dot(delta.normalized) < .55) {
        edgeFacing = math.atan2(delta.x, -delta.z);
      }
      next = CafeCamera(
        position: slide,
        yaw: camera.yaw,
        pitch: camera.pitch,
        lens: camera.lens,
      );
    }
    _advanceFreeStep(next, dt, animate, edgeFacing: edgeFacing);
    return true;
  }

  void _advanceFreeStep(
    CafeCamera next,
    double dt,
    bool animate, {
    double? edgeFacing,
  }) {
    final transferred = world.doorDistance(next.position) > 0;
    if (transferred) {
      next = world.linkedCamera(next);
      if (edgeFacing != null) edgeFacing += world.linkedYawOffset;
      _crossDoor();
      contextId = null;
    }
    if (!animate) {
      final direction = next.position - camera.position;
      if (direction.length > .00001) {
        bodyYaw = edgeFacing ?? math.atan2(direction.x, -direction.z);
        if (!_lookingWhileSteering) {
          next = next.look(next.yaw - bodyYaw, 0);
        }
        _followYaw = bodyYaw;
      }
    }
    advanceCamera(
      next,
      dt: dt,
      walking: animate,
      transferred: transferred,
      edgeFacing: edgeFacing,
    );
  }

  void step(double sideways, double ahead) {
    if (using ||
        heldId != null ||
        resting ||
        seat != null ||
        !sideways.isFinite ||
        !ahead.isFinite) {
      return;
    }
    if (travelling) look(0, 0);
    final next = camera.moved(sideways, ahead);
    if (!world.clearWalkingSegment(camera.position, next.position)) return;
    destination = null;
    travelling = false;
    journey = [];
    arrival = null;
    _pendingSeat = null;
    _pendingChairId = null;
    activeChairId = null;
    request++;
    _advanceFreeStep(next, .2, true);
    stopWalking(smooth: true);
  }
}
