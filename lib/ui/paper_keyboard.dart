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
  final focus = focusNode ?? FocusManager.instance.primaryFocus;
  if (focusNode != null && !focusNode.hasFocus) return true;
  final editable = focus?.context?.findAncestorStateOfType<EditableTextState>();
  final value = (controller ?? editable?.widget.controller)?.value;
  if (value != null &&
      value.isComposingRangeValid &&
      !value.composing.isCollapsed) {
    return false;
  }
  focus?.unfocus();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android)) {
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }
  return true;
}
