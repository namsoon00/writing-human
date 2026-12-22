import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'paper.dart';
import 'paper_layout.dart';
import 'paper_keyboard.dart';

class PaperSearchField extends StatelessWidget {
  const PaperSearchField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.focusNode,
    required this.hint,
    this.label,
    this.autofocus = false,
    this.dismissOnOutside = false,
    this.enabled = true,
    this.maxLength,
    this.showIcon = true,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String? label;
  final bool autofocus, enabled, showIcon, dismissOnOutside;
  final int? maxLength;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onClear;

  void _placeCaret(TapUpDetails details) {
    final value = controller.value;
    if (!enabled ||
        (value.isComposingRangeValid && !value.composing.isCollapsed)) {
      return;
    }
    final editor = focusNode.context
        ?.findAncestorStateOfType<EditableTextState>();
    if (editor == null || ModalRoute.isCurrentOf(editor.context) == false) {
      return;
    }
    editor.hideToolbar();
    editor.renderEditable.selectPositionAt(
      from: details.globalPosition,
      cause: SelectionChangedCause.tap,
    );
    editor.requestKeyboard();
  }

  @override
  Widget build(BuildContext context) {
    final input = TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      enabled: enabled,
      maxLength: maxLength,
      autocorrect: false,
      cursorColor: brandInk,
      cursorWidth: 1.4,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: dismissOnOutside ? (_) {} : null,
      onTapUpOutside: dismissOnOutside
          ? (_) => dismissPaperKeyboard(
              focusNode: focusNode,
              controller: controller,
            )
          : null,
      decoration: InputDecoration(
        hintText: hint,
        labelText: label,
        hintStyle: const TextStyle(color: muted),
        prefixIcon: showIcon
            ? const Icon(CupertinoIcons.search, size: 17, color: brandInk)
            : null,
        prefixIconConstraints: const BoxConstraints(minWidth: 34),
        suffixIcon: onClear == null
            ? null
            : IconButton(
                tooltip: '검색 지우기',
                onPressed: enabled ? onClear : null,
                icon: const Icon(CupertinoIcons.xmark_circle, size: 17),
              ),
        filled: false,
        isDense: true,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: const UnderlineInputBorder(borderSide: BorderSide(color: line)),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: brandInk, width: 1.25),
        ),
        disabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: line),
        ),
      ),
    );
    return Semantics(
      identifier: 'paper-search-input',
      child: enabled && defaultTargetPlatform == TargetPlatform.iOS
          ? Stack(
              children: [
                input,
                PositionedDirectional(
                  start: 0,
                  end: onClear == null ? 0 : PaperLayout.minTarget,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    excludeFromSemantics: true,
                    supportedDevices: const {PointerDeviceKind.touch},
                    onTapUp: _placeCaret,
                  ),
                ),
              ],
            )
          : input,
    );
  }
}
