import 'package:flutter/material.dart';

import '../data/model.dart';
import 'paper.dart';
import 'reflection_ink.dart';

const _thoughtHeading = '읽고 나서';

class PaperThoughtAction extends StatelessWidget {
  const PaperThoughtAction({
    super.key,
    required this.expanded,
    required this.onPressed,
  });

  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: line)),
    ),
    child: Center(
      child: TextFieldTapRegion(
        child: Semantics(
          expanded: expanded,
          child: TextButton(
            key: const ValueKey('writing-thought'),
            onPressed: onPressed,
            style: TextButton.styleFrom(
              foregroundColor: brandInk,
              minimumSize: const Size.square(kMinInteractiveDimension),
              visualDensity: VisualDensity.standard,
            ),
            child: const Text(
              '내 생각',
              style: TextStyle(
                fontSize: 14,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class PaperThoughtMargin extends StatefulWidget {
  const PaperThoughtMargin({
    super.key,
    required this.value,
    required this.style,
    required this.focusNode,
    required this.onChanged,
    required this.onEditingState,
  });

  final String value;
  final WritingStyle style;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final void Function(bool focused, bool composing) onEditingState;

  @override
  State<PaperThoughtMargin> createState() => _PaperThoughtMarginState();
}

class _PaperThoughtMarginState extends State<PaperThoughtMargin> {
  late String _committed = widget.value;
  late final _text = TextEditingController(text: _committed);

  bool get _composing =>
      _text.value.isComposingRangeValid && !_text.value.composing.isCollapsed;

  @override
  void initState() {
    super.initState();
    _text.addListener(_observe);
    widget.focusNode.addListener(_observe);
  }

  @override
  void didUpdateWidget(PaperThoughtMargin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value &&
        widget.value != _text.text &&
        !_composing) {
      _committed = widget.value;
      _text.removeListener(_observe);
      _text.text = widget.value;
      _text.addListener(_observe);
    }
  }

  void _observe() {
    final composing = _composing;
    if (!composing && _text.text != _committed) {
      _committed = _text.text;
      widget.onChanged(_committed);
    }
    widget.onEditingState(widget.focusNode.hasFocus, composing);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_observe);
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final font = reflectionHandwriting.copyWith(
      fontSize: style.fontSize,
      height: 1.8,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.focusNode.requestFocus,
            child: const Text(
              _thoughtHeading,
              style: TextStyle(color: brandInk, fontSize: 12, height: 1.4),
            ),
          ),
        ),
        Semantics(
          label: _thoughtHeading,
          child: TextField(
            key: const ValueKey('record-thought-text'),
            controller: _text,
            focusNode: widget.focusNode,
            style: font,
            cursorColor: brandInk,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textAlignVertical: TextAlignVertical.top,
            minLines: 1,
            maxLines: null,
            decoration: const InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }
}
