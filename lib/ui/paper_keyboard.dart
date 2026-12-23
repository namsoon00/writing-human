import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Releases the current input without rewriting its selection or composition.
/// Native mobile keyboards can outlive the route that opened them.
bool dismissPaperKeyboard({
  FocusNode? focusNode,
  TextEditingController? controller,
}) {
  final primary = FocusManager.instance.primaryFocus;
  final focus = focusNode ?? primary;
  // A tap on a navigation control may release focus before its action runs.
  // Still dismiss the lingering keyboard unless another editable owns it.
  if (focusNode != null &&
      !focusNode.hasFocus &&
      primary?.context?.findAncestorStateOfType<EditableTextState>() != null) {
    return true;
  }
  final editable = focus?.context?.findAncestorStateOfType<EditableTextState>();
  final value = (controller ?? editable?.widget.controller)?.value;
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
