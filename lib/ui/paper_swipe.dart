import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// One deliberate horizontal gesture turns one sheet. Vertical scrolling,
/// taps and long presses still go to the paper’s editing surface.
class PaperSwipe extends StatefulWidget {
  const PaperSwipe({
    super.key,
    required this.child,
    this.onPrevious,
    this.onNext,
    this.touchOnly = false,
    this.onTurnStart,
    this.onTurnOrigin,
    this.onTurnUpdate,
    this.onTurnEnd,
    this.onTurnCancel,
  });
  final Widget child;
  final VoidCallback? onPrevious, onNext;
  final bool touchOnly;
  final VoidCallback? onTurnStart, onTurnCancel;
  final ValueChanged<Offset>? onTurnOrigin;
  final ValueChanged<double>? onTurnUpdate;
  final void Function(double distance, double velocity)? onTurnEnd;
  @override
  State<PaperSwipe> createState() => _PaperSwipeState();
}

class _PaperSwipeState extends State<PaperSwipe> {
  double distance = 0, originX = 0;
  bool accepted = false;
  late final _PaperDragRecognizer drag;

  @override
  void initState() {
    super.initState();
    drag = _PaperDragRecognizer(debugOwner: this)
      ..dragStartBehavior = DragStartBehavior.down
      ..onStart = (details) {
        accepted = true;
        distance = 0;
        originX = details.localPosition.dx;
        widget.onTurnStart?.call();
        widget.onTurnOrigin?.call(details.localPosition);
      }
      ..onUpdate = (details) {
        distance = details.localPosition.dx - originX;
        widget.onTurnUpdate?.call(distance);
      }
      ..onCancel = () {
        distance = 0;
        if (accepted) widget.onTurnCancel?.call();
        accepted = false;
      }
      ..onEnd = (details) {
        accepted = false;
        final dx = distance, speed = details.primaryVelocity ?? 0;
        distance = 0;
        if (widget.onTurnEnd != null) {
          widget.onTurnEnd!(dx, speed);
          return;
        }
        if (dx.abs() < 64 && !(dx.abs() >= 36 && speed.abs() >= 500)) {
          return;
        }
        if (speed.abs() >= 500 && dx * speed < 0) return;
        if (dx < 0) widget.onNext?.call();
        if (dx > 0) widget.onPrevious?.call();
      };
  }

  bool get enabled => widget.onPrevious != null || widget.onNext != null;

  @override
  void dispose() {
    drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SwipeRegion(
    onDown: (event) {
      if (enabled &&
          (!widget.touchOnly || event.kind != PointerDeviceKind.mouse)) {
        drag
          ..shortTouchSwipe = widget.touchOnly
          ..addPointer(event);
      }
    },
    onPanZoom: (event) {
      if (enabled) drag.addPointerPanZoom(event);
    },
    child: widget.child,
  );
}

class _PaperDragRecognizer extends HorizontalDragGestureRecognizer {
  _PaperDragRecognizer({super.debugOwner});

  bool shortTouchSwipe = false;
  double _verticalTravel = 0;

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent && event.kind == PointerDeviceKind.touch) {
      _verticalTravel += event.delta.dy;
    }
    super.handleEvent(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    if (!shortTouchSwipe || pointerDeviceKind != PointerDeviceKind.touch) {
      return super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      );
    }
    // Take ownership of a short horizontal drag before the editor treats it
    // as a tap. The turn itself still has a separate distance threshold.
    // Keep this touch threshold in sync with the web paper tap bridge.
    final horizontalTravel = globalDistanceMoved.abs();
    return horizontalTravel > 6 && horizontalTravel > _verticalTravel.abs();
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _verticalTravel = 0;
    super.didStopTrackingLastPointer(pointer);
  }
}

class _SwipeRegion extends SingleChildRenderObjectWidget {
  const _SwipeRegion({
    required this.onDown,
    required this.onPanZoom,
    required super.child,
  });
  final PointerDownEventListener onDown;
  final PointerPanZoomStartEventListener onPanZoom;
  @override
  _SwipeHitBox createRenderObject(BuildContext context) =>
      _SwipeHitBox(onDown, onPanZoom);
  @override
  void updateRenderObject(BuildContext context, _SwipeHitBox renderObject) {
    renderObject
      ..onDown = onDown
      ..onPanZoom = onPanZoom;
  }
}

class _SwipeHitBox extends RenderProxyBox {
  _SwipeHitBox(this.onDown, this.onPanZoom);
  PointerDownEventListener onDown;
  PointerPanZoomStartEventListener onPanZoom;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    // Register the horizontal recognizer before the editor's pan recognizer.
    // It only wins on horizontal intent; tap/long-press/vertical scroll
    // recognizers can still win. No editing value or pointer is synthesized.
    result.add(BoxHitTestEntry(this, position));
    hitTestChildren(result, position: position);
    return true;
  }

  @override
  void handleEvent(PointerEvent event, HitTestEntry entry) {
    if (event is PointerDownEvent) onDown(event);
    if (event is PointerPanZoomStartEvent) onPanZoom(event);
  }
}
