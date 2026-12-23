import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Releases the current input without rewriting its selection or composition.
/// Native mobile keyboards can outlive the route that opened them.
bool dismissPaperKeyboard({
  FocusNode? focusNode,
  TextEditingController? controller,
  bool dismissUnfocused = false,
}) {
  final focus = focusNode ?? FocusManager.instance.primaryFocus;
  final focused = focus?.hasFocus == true;
  // A notebook navigation tap can release focus before its action runs.
  // Other callers may have an inactive field while a new input is open.
  if (focusNode != null && !focused && !dismissUnfocused) return true;
  final value =
      controller?.value ??
      (focused
          ? focus?.context
                ?.findAncestorStateOfType<EditableTextState>()
                ?.widget
                .controller
                .value
          : null);
  if (value != null &&
      value.isComposingRangeValid &&
      !value.composing.isCollapsed) {
    return false;
  }
  focus?.unfocus();
  if (defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android) {
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }
  return true;
}
