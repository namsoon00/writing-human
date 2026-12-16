import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

/// A touch that begins on a grip owns that pointer before the page can scroll.
class PhotoHandleDragRecognizer extends OneSequenceGestureRecognizer {
  PhotoHandleDragRecognizer()
    : super(allowedButtonsFilter: (buttons) => buttons == kPrimaryButton);

  bool Function(Offset point)? acceptsPointer;
  ValueChanged<Offset>? onStart;
  ValueChanged<Offset>? onUpdate;
  ValueChanged<Offset>? onEnd;
  VoidCallback? onCancel;

  PointerDownEvent? _down;
  bool _accepted = false;

  @override
  String get debugDescription => 'photo selection handle';

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _down == null &&
      acceptsPointer?.call(event.position) == true &&
      super.isPointerAllowed(event);

  @override
  void handleNonAllowedPointer(PointerDownEvent event) {}

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _down = event;
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void acceptGesture(int pointer) {
    if (_down case final event? when event.pointer == pointer) {
      _accepted = true;
      onStart?.call(event.position);
    }
  }

  @override
  void rejectGesture(int pointer) => stopTrackingPointer(pointer);

  @override
  void handleEvent(PointerEvent event) {
    if (_accepted) {
      switch (event) {
        case PointerMoveEvent():
          onUpdate?.call(event.position);
        case PointerUpEvent():
          onEnd?.call(event.position);
        case PointerCancelEvent():
          onCancel?.call();
      }
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _down = null;
    _accepted = false;
  }
}
