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
  final _scroll = ScrollController();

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
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final font = reflectionHandwriting.copyWith(
      fontSize: style.fontSize * 1.2,
      height: 1.5,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (constraints.maxHeight >=
                MediaQuery.textScalerOf(context).scale(style.fontSize) * 1.8 +
                    28)
              const ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Text(
                    _thoughtHeading,
                    style: TextStyle(color: brandInk, fontSize: 12),
                  ),
                ),
              ),
            Expanded(
              child: CustomPaint(
                painter: WritingGuides(
                  top: 6,
                  left: 0,
                  right: 0,
                  lineHeight:
                      MediaQuery.textScalerOf(context).scale(style.fontSize) *
                      1.8,
                  scroll: 0,
                  enabled: style.guides,
                  controller: _scroll,
                ),
                child: Semantics(
                  label: _thoughtHeading,
                  child: TextField(
                    key: const ValueKey('record-thought-text'),
                    controller: _text,
                    focusNode: widget.focusNode,
                    scrollController: _scroll,
                    style: font,
                    cursorColor: brandInk,
                    keyboardType: TextInputType.multiline,
                    textAlignVertical: TextAlignVertical.top,
                    maxLines: null,
                    expands: true,
                    decoration: const InputDecoration(
                      hintText: '생각을 적어 보세요.',
                      hintStyle: TextStyle(color: muted),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
