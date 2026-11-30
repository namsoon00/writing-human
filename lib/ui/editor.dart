import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../cafe/cafe_home.dart';
import '../cafe/cafe_space.dart';
import '../data/model.dart';
import '../source/original_scene.dart';
import '../source/transcription_comparison.dart';
import '../source/page_originals.dart';
import 'notebook_reflection.dart';
import 'paper.dart';
import 'ink_reveal.dart';
import 'paper_highlighter.dart';
import 'paper_tool.dart';
import 'paper_text_zoom.dart';
import 'paper_selection_menu.dart';
import 'writing_pen.dart';
import 'handwriting_strokes.dart';
import 'writing_sound.dart';
import 'pencil_marks.dart';
import 'transcription_reference.dart';
import 'transcription_scene_note.dart';
import 'cafe_reading.dart';
import 'transcription_guide.dart';
import 'editable_geometry.dart';
import 'page_originals_panel.dart';
import 'paper_panel.dart';
import 'cafe_desk.dart';

class PageEditor extends StatefulWidget {
  const PageEditor({
    super.key,
    required this.page,
    required this.onChanged,
    this.style = const WritingStyle(),
    this.focusNode,
    this.onEditingState,
    this.showFirstWritingHint = false,
    this.onFontSizeChanged,
    this.onAddOriginal,
    this.onRemoveOriginal,
    this.onWriteWithoutOriginal,
    this.onEraseHighlight,
    this.onHighlight,
    this.paperTool = PaperTool.writing,
    this.keyboardOverlap = 0,
    this.keyboardActive = false,
    this.cafeFocus = false,
    this.deskPen = CafeDeskPen.fountain,
    this.onCafeFreePage,
    this.onFindOriginal,
    this.originals = const [],
    this.guidedOriginal,
    this.reveal,
    this.startAtTopRequest,
  });
  final FocusNode? focusNode;
  final bool showFirstWritingHint, cafeFocus;
  final CafeDeskPen deskPen;
  final VoidCallback? onAddOriginal, onWriteWithoutOriginal;
  final VoidCallback? onFindOriginal, onCafeFreePage;
  final ValueChanged<String>? onRemoveOriginal;
  final ValueChanged<double>? onFontSizeChanged;
  final void Function(bool focused, bool composing)? onEditingState;
  final WritingPage page;
  final WritingStyle style;
  final void Function(String, String, int, int, double) onChanged;
  final void Function(String, int, int)? onEraseHighlight, onHighlight;
  final PaperTool paperTool;
  final List<RegisteredOriginal> originals;
  final RegisteredOriginal? guidedOriginal;
  final double keyboardOverlap;
  final bool keyboardActive;
  final ({int offset, int request})? reveal;
  final int? startAtTopRequest;
  @override
  State<PageEditor> createState() => _PageEditorState();
}

class _PageEditorState extends State<PageEditor> with WidgetsBindingObserver {
  late final PencilTextController text;
  late final _WritingScrollController scroll;
  late TextEditingValue _observedText;
  PaperSound? _sound;
  final _guideLayout = TextPainter();
  TranscriptionComparison? _comparison;
  Object? _comparisonKey;
  TranscriptionComparison? _progressComparison;
  Object? _progressKey;
  TranscriptionProgress? _progress;
  (String, String, int?, int?)? _sceneKey;
  OriginalScene? _scene;

  OriginalScene? _contextFor(RegisteredOriginal original) {
    final range = original.writingRange;
    final key = (original.text, original.citation, range?.start, range?.end);
    if (key != _sceneKey) {
      _sceneKey = key;
      _scene = OriginalScene.forOriginal(original);
    }
    return _scene;
  }

  List<PagePassage> get _passages => PagePassage.afterEdit(
    widget.page.text,
    text.text,
    pageOriginals(widget.page, widget.originals),
    insertionEnd: text.selection.isCollapsed
        ? text.selection.extentOffset
        : null,
  );
  PagePassage? get _activePassage {
    final value = text.value;
    final offset = value.isComposingRangeValid && !value.composing.isCollapsed
        ? value.composing.start
        : value.selection.extentOffset;
    return passageAt(_passages, offset.clamp(0, value.text.length));
  }

  RegisteredOriginal? get _guidedSource {
    final passage = _activePassage;
    return passage == null ? null : passageOriginal(passage);
  }

  void _updateComparison(
    PagePassage? passage,
    RegisteredOriginal? source,
    int sourceOffset,
  ) {
    final key = (
      passage?.id,
      source?.text,
      source?.writingRange,
      sourceOffset,
      passage?.referenceOnly,
    );
    if (_comparisonKey == key) return;
    _comparisonKey = key;
    _comparison =
        source?.canTranscribe == true && passage?.referenceOnly != true
        ? TranscriptionComparison(source!, sourceOffset: sourceOffset)
        : null;
  }

  TranscriptionProgress? _notebookProgress(
    PagePassage? passage,
    RegisteredOriginal? source,
    int end,
  ) {
    if (widget.cafeFocus ||
        passage == null ||
        passage.referenceOnly ||
        source?.canTranscribe != true) {
      return null;
    }
    final key = (
      passage.id,
      source!.text,
      source.writingRange,
      passage.sourceOffset,
    );
    if (_progressKey != key) {
      _progressKey = key;
      _progressComparison = TranscriptionComparison(
        source,
        sourceOffset: passage.sourceOffset,
      );
      _progress = null;
    }
    if (!_composing) {
      _progress = _progressComparison!.progressFor(
        text.text.substring(passage.start, end),
      );
    }
    return _progress;
  }

  void _startPersonalWriting() {
    if (_composing || widget.paperTool != PaperTool.writing) return;
    final existing = text.text;
    final after = existing.substring(existing.trimRight().length);
    final newlines = '\n'.allMatches(after).length;
    final next = existing + '\n' * math.max(0, 2 - newlines);
    // This is an explicit action on the paper. IME listeners only observe.
    text.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    focus.requestFocus();
  }

  void _selectOriginal(PagePassage passage) {
    if (_composing || widget.paperTool != PaperTool.writing) return;
    text.selection = TextSelection.collapsed(
      offset: passage.start.clamp(0, text.text.length),
    );
    focus.requestFocus();
    _followWritingLine();
  }

  Future<void> _showPageOriginals() async {
    if (_composing) return;
    focus.unfocus();
    final passages = _passages;
    final route = paperSheetRoute<PageOriginalChoice>(
      (_) => PageOriginalsPanel(
        passages: passages,
        textLength: text.text.length,
        style: widget.style,
        selectedId: _activePassage?.id,
      ),
    );
    final choice = await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted || choice == null || _composing) return;
    switch (choice.action) {
      case PageOriginalAction.jump:
        final passage = _passages.where((p) => p.id == choice.id).firstOrNull;
        if (passage != null) _selectOriginal(passage);
      case PageOriginalAction.remove:
        if (choice.id != null) widget.onRemoveOriginal?.call(choice.id!);
      case PageOriginalAction.add:
        widget.onAddOriginal?.call();
      case PageOriginalAction.free:
        widget.onWriteWithoutOriginal?.call();
        focus.requestFocus();
    }
  }

  late final focus = widget.focusNode ?? FocusNode();
  bool restoring = true;
  final fieldRenderKey = GlobalKey();

  double? _zoomSize;
  double _zoomStartSize = 20;
  bool _zoomBlocked = false;

  void _startTextZoom() {
    _zoomBlocked = _composing || widget.paperTool != PaperTool.writing;
    _zoomStartSize = widget.style.fontSize;
    _editable?.hideToolbar();
  }

  void _updateTextZoom(double scale) {
    if (_zoomBlocked || _composing) return;
    final size = (_zoomStartSize * scale)
        .clamp(WritingStyle.minFontSize, WritingStyle.maxFontSize)
        .roundToDouble();
    if (_zoomSize != size) setState(() => _zoomSize = size);
  }

  void _endTextZoom() {
    final size = _zoomSize;
    if (size != null && !_zoomBlocked && !_composing) {
      widget.onFontSizeChanged?.call(size);
    }
    if (mounted) setState(() => _zoomSize = null);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    focus.addListener(_focusChanged);
    final p = widget.page;
    text = PencilTextController(
      annotatedText: p.text,
      marks: p.pencilMarks,
      choice: widget.style.bookDetails.pencil,
      showComposingUnderline: !widget.cafeFocus,
      value: TextEditingValue(
        text: p.text,
        selection: TextSelection(
          baseOffset: p.base.clamp(0, p.text.length),
          extentOffset: p.extent.clamp(0, p.text.length),
        ),
      ),
    );
    final initialOffset = widget.startAtTopRequest == null ? p.scroll : 0.0;
    scroll = _WritingScrollController(
      initialScrollOffset: initialOffset,
      lastLineExtent: _lastLineExtent,
    );
    _prepareReveal();
    _updateSound();
    _observedText = text.value;
    text.addListener(_textChanged);
    scroll.addListener(_save);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      restoring = false;
      _emitEditingState();
    });
  }

  @override
  void didUpdateWidget(PageEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    text.annotatedText = widget.page.text;
    text.marks = widget.page.pencilMarks;
    text.choice = widget.style.bookDetails.pencil;
    text.showComposingUnderline = !widget.cafeFocus;
    if (oldWidget.style.writingSound != widget.style.writingSound ||
        oldWidget.style.writingSoundVolume != widget.style.writingSoundVolume) {
      _updateSound();
    }
    if (widget.reveal != null && widget.reveal != oldWidget.reveal) {
      _prepareReveal();
    } else if (widget.startAtTopRequest != oldWidget.startAtTopRequest &&
        !focus.hasFocus) {
      final offset = widget.startAtTopRequest == null
          ? widget.page.scroll
          : 0.0;
      scroll.layoutOffset = (_) => offset;
      _markEditableForLayout();
    }
  }

  void _markEditableForLayout() {
    findEditable(
      fieldRenderKey.currentContext?.findRenderObject(),
    )?.markNeedsLayout();
  }

  void _prepareReveal() {
    final reveal = widget.reveal;
    if (reveal == null || focus.hasFocus) return;
    scroll.layoutOffset = (pixels) {
      final editable = findEditable(
        fieldRenderKey.currentContext?.findRenderObject(),
      );
      if (editable == null || !editable.hasSize) return pixels;
      final endpoint = editable
          .getEndpointsForSelection(
            TextSelection.collapsed(
              offset: reveal.offset.clamp(0, text.text.length),
            ),
          )
          .single
          .point;
      return pixels + endpoint.dy - editable.preferredLineHeight - 16;
    };
    _markEditableForLayout();
  }

  void _emitEditingState() {
    if (!restoring) {
      widget.onEditingState?.call(
        focus.hasFocus,
        (text.value.isComposingRangeValid && !text.value.composing.isCollapsed),
      );
    }
  }

  double? _centeredLine;
  bool _centerQueued = false;

  void _followWritingLine() {
    if (_centerQueued || _guidedSource == null) return;
    _centerQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerQueued = false;
      if (!mounted || !scroll.hasClients) return;
      final anchor = scroll.writingCenter;
      final position = scroll.position;
      if (anchor == null || !focus.hasFocus) return;
      final selection = text.selection;
      if (_composing || !selection.isValid || !selection.isCollapsed) return;
      final editable = findEditable(
        fieldRenderKey.currentContext?.findRenderObject(),
      );
      if (editable == null || !editable.hasSize) return;
      final caret = editable.getLocalRectForCaret(selection.extent);
      final line = scroll.offset + caret.center.dy;
      if (_centeredLine != null && (line - _centeredLine!).abs() < 1) return;
      _centeredLine = line;
      final target = (line - anchor).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((target - scroll.offset).abs() >= 1) scroll.jumpTo(target);
    });
  }

  double _lastLineExtent(double pixels, double anchor) {
    final editable = findEditable(
      fieldRenderKey.currentContext?.findRenderObject(),
    );
    if (editable == null || !editable.hasSize) return 0;
    final lineEnd = editable
        .getEndpointsForSelection(
          TextSelection.collapsed(offset: text.text.length),
        )
        .single
        .point
        .dy;
    // The line endpoint is available while parent transforms are still in layout.
    return pixels + lineEnd - editable.preferredLineHeight / 2 - anchor + 2;
  }

  void _focusChanged() {
    if (!focus.hasFocus) _sound?.pause();
    _emitEditingState();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _sound?.pause();
  }

  void _updateSound() {
    final style = widget.style;
    if (!style.writingSound || style.writingSoundVolume == 0) {
      _closeSound();
      return;
    }
    final volume = style.writingSoundVolume / 100;
    (_sound ??= PaperSound.writing()).writingVolume = volume;
  }

  void _closeSound() {
    final sound = _sound;
    _sound = null;
    if (sound != null) unawaited(sound.dispose());
  }

  void _textChanged() {
    final previous = _observedText;
    final next = _observedText = text.value;
    if (_guidedSource != null &&
        previous.text == next.text &&
        previous.composing != next.composing) {
      findEditable(
        fieldRenderKey.currentContext?.findRenderObject(),
      )?.markNeedsLayout();
    }
    if (previous.text != next.text || previous.composing != next.composing) {
      _followWritingLine();
      if (!widget.cafeFocus && _guidedSource != null) setState(() {});
    }
    _save();
    final sound = _sound;
    if (sound != null && !restoring && focus.hasFocus) {
      sound.write(
        newWritingStrokes(previous, next),
        () => mounted && focus.hasFocus,
      );
    }
  }

  void _save() {
    if (restoring) {
      return;
    }
    _emitEditingState();
    // Observe IME text, selection and scroll without rewriting the controller.
    final value = text.value;
    widget.onChanged(
      widget.page.id,
      value.text,
      value.selection.baseOffset,
      value.selection.extentOffset,
      scroll.hasClients
          ? scroll.offset.clamp(0.0, scroll.position.maxScrollExtent)
          : 0,
    );
  }

  Widget _selectionMenu(BuildContext context, EditableTextState state) {
    final value = text.value;
    final selection = value.selection;
    if (!selection.isValid ||
        selection.end > value.text.length ||
        (value.isComposingRangeValid && !value.composing.isCollapsed)) {
      return const SizedBox.shrink();
    }
    final native = {
      for (final item in state.contextMenuButtonItems) item.type: item,
    };
    final paste = native[ContextMenuButtonType.paste];
    final selectAll = native[ContextMenuButtonType.selectAll];
    final editActions = <ContextMenuButtonItem>[];
    final writingActions = <ContextMenuButtonItem>[];
    final otherActions = <ContextMenuButtonItem>[];
    if (selection.isCollapsed) {
      final caret = selection.extentOffset;
      final start = caret == 0
          ? 0
          : value.text.lastIndexOf('\n', caret - 1) + 1;
      final end = value.text.indexOf('\n', caret);
      final blankLine = value.text
          .substring(start, end < 0 ? value.text.length : end)
          .trim()
          .isEmpty;
      if (paste != null) editActions.add(paste);
      if (!blankLine && selectAll != null) editActions.add(selectAll);
    } else {
      for (final type in [
        ContextMenuButtonType.copy,
        ContextMenuButtonType.cut,
      ]) {
        final item = native[type];
        if (item != null) editActions.add(item);
      }
      if (paste != null) otherActions.add(paste);
      if (selectAll != null) otherActions.add(selectAll);
      final marked = widget.page.pencilMarks.any(
        (m) => m.start < selection.end && selection.start < m.end,
      );
      final change = marked ? widget.onEraseHighlight : widget.onHighlight;
      if (change != null) {
        writingActions.add(
          ContextMenuButtonItem(
            label: marked ? '밑칠 지우기' : '밑칠하기',
            onPressed: () {
              if (text.value != value) return;
              state.hideToolbar(false);
              change(widget.page.id, selection.start, selection.end);
            },
          ),
        );
      }
    }
    if (editActions.isEmpty && writingActions.isEmpty && otherActions.isEmpty) {
      return const SizedBox.shrink();
    }
    return PaperSelectionMenu(
      anchors: state.contextMenuAnchors,
      editActions: editActions,
      writingActions: writingActions,
      otherActions: otherActions,
    );
  }

  void _dismissKeyboard() {
    if (_composing) return;
    focus.unfocus();
  }

  Widget _dismissGutter() => TextFieldTapRegion(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _dismissKeyboard,
    ),
  );

  Future<void> _readCafeReference(RegisteredOriginal source) async {
    if (_composing || ModalRoute.isCurrentOf(context) != true) return;
    focus.unfocus();
    await showCafeOriginal(
      context,
      title: '원문',
      original: source,
      showRoom: false,
      backLabel: '필사 노트',
    );
  }

  bool get _composing =>
      (text.value.isComposingRangeValid && !text.value.composing.isCollapsed);

  EditableTextState? get _editable {
    EditableTextState? result;
    void visit(Element child) {
      if (result != null) return;
      if (child is StatefulElement && child.state is EditableTextState) {
        result = child.state as EditableTextState;
      } else {
        child.visitChildren(visit);
      }
    }

    fieldRenderKey.currentContext?.visitChildElements(visit);
    return result;
  }

  void _placeCaret(TapUpDetails details) {
    final editor = _editable;
    if (editor == null || _composing) return;
    final render = editor.renderEditable;
    final lastLine = render.getLocalRectForCaret(
      TextPosition(offset: text.text.length),
    );
    final belowLastLine =
        render.globalToLocal(details.globalPosition).dy >
        lastLine.bottom +
            math.max(4.0, (render.preferredLineHeight - lastLine.height) / 2);
    editor.hideToolbar();
    editor.renderEditable.selectPositionAt(
      from: belowLastLine
          ? render.localToGlobal(lastLine.center)
          : details.globalPosition,
      cause: SelectionChangedCause.tap,
    );
    // A tap at the same caret can leave selection unchanged while the
    // software keyboard is hidden.
    editor.requestKeyboard();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _closeSound();
    text.removeListener(_textChanged);
    scroll.removeListener(_save);
    text.dispose();
    scroll.dispose();
    _guideLayout.dispose();
    focus.removeListener(_focusChanged);
    if (widget.focusNode == null) {
      focus.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = _zoomSize == null
        ? widget.style
        : widget.style.copy(fontSize: _zoomSize);
    final bodyStyle = writingTextStyle(
      style.fontIndex,
      size: style.fontSize,
      color: penColors[style.penIndex],
      useDevelopmentTypeface: style.useDevelopmentTypeface,
    );
    final tool = widget.paperTool;
    final marking = tool != PaperTool.writing;
    final showCafeStrokes =
        style.useDevelopmentTypeface &&
        !marking &&
        (widget.cafeFocus || CafeEditorial.isDailyRecord(widget.page.recordId));
    final stroke = tool == PaperTool.eraser
        ? widget.onEraseHighlight
        : widget.onHighlight;
    final preciseSelection = defaultTargetPlatform == TargetPlatform.iOS;
    return LayoutBuilder(
      builder: (context, constraints) {
        final overlap = widget.keyboardOverlap;
        final paperHeight = math.max(0.0, constraints.maxHeight - overlap);
        final padding = widget.cafeFocus
            ? const EdgeInsets.fromLTRB(22, 14, 24, 14)
            : writingPagePadding(constraints.biggest);
        final writingMargins = EdgeInsets.only(
          left: padding.left,
          right: padding.right,
        );
        final passages = _passages;
        final active = _activePassage;
        final source = active == null ? null : passageOriginal(active);
        final value = text.value;
        final caret = _composing
            ? value.composing.start
            : value.selection.extentOffset;
        final point = active?.comparisonStartAt(caret);
        final sourceOffset = point?.source ?? 0;
        _updateComparison(active, source, sourceOffset);
        final start = point?.writing ?? 0;
        final end = active == null
            ? text.text.length
            : passageEnd(passages, active, text.text.length);
        final progress = _notebookProgress(active, source, end);
        final complete = progress?.complete == true;
        final writingEnd = complete
            ? (active!.start + progress!.writingEnd).clamp(0, end)
            : end;
        final atLastPassage =
            active?.id == passages.lastOrNull?.id && end == text.text.length;
        final canWriteThought =
            complete &&
            atLastPassage &&
            (writingEnd >= end ||
                text.text.substring(writingEnd, end).trim().isEmpty);
        final hasChosenGuide = source?.canTranscribe == true;
        final scaler = MediaQuery.textScalerOf(context);
        final keyboardVisible =
            widget.keyboardActive ||
            overlap > 0 ||
            MediaQuery.viewInsetsOf(context).bottom > 0;
        final selection = text.selection;
        final showInlineGuide =
            !widget.cafeFocus &&
            _comparison != null &&
            !complete &&
            !keyboardVisible &&
            selection.isCollapsed &&
            selection.extentOffset == text.text.length &&
            atLastPassage;
        final referenceStyle = writingTextStyle(
          style.fontIndex,
          size: widget.cafeFocus
              ? (style.fontSize * .78).clamp(16, 22)
              : (style.fontSize * .8).clamp(14, 22),
          color: ink,
          useDevelopmentTypeface: style.useDevelopmentTypeface,
        ).copyWith(height: widget.cafeFocus ? 1.48 : 1.35);
        final sourcePadding = widget.cafeFocus
            ? const EdgeInsets.fromLTRB(17, 7, 17, 7)
            : EdgeInsets.zero;
        final sourceGap = widget.cafeFocus ? 9.0 : 0.0;
        final lineHeight = scaler.scale(style.fontSize) * 1.8;
        final minimumReferenceHeight = widget.cafeFocus
            ? 0.0
            : kMinInteractiveDimension;
        final sourceWidth = widget.cafeFocus
            ? constraints.maxWidth - sourcePadding.horizontal
            : constraints.maxWidth - writingMargins.horizontal;
        final quote = source?.text
            .substring(
              source.writingRange?.start ?? 0,
              source.writingRange?.end,
            )
            .trimLeft();
        final referenceLines = widget.cafeFocus
            ? (keyboardVisible ? 1 : 2)
            : keyboardVisible
            ? 3
            : 4;
        double referenceFor(double height, int lines) =>
            TranscriptionReference.heightForText(
              style: referenceStyle,
              scaler: scaler,
              maxLines: lines,
              minimumHeight: minimumReferenceHeight,
              availableHeight: math.max(0, height),
              // Longer originals use the full scroll viewport without
              // laying out the whole passage to size the panel.
              text: widget.cafeFocus || (quote?.length ?? 0) <= 300
                  ? quote
                  : null,
              width: sourceWidth,
            );

        final typingWithReference =
            !widget.cafeFocus && keyboardVisible && hasChosenGuide && !complete;
        final typingReferenceHeight = typingWithReference
            ? referenceFor(paperHeight - lineHeight, 3)
            : 0.0;
        var visiblePadding = padding.copyWith(
          top: !widget.cafeFocus && hasChosenGuide && keyboardVisible
              ? math.min(
                  writingPagePadding(
                    Size(constraints.maxWidth, paperHeight),
                  ).top,
                  paperHeight / 8,
                )
              : padding.top,
          bottom: overlap > 0 ? 12 : padding.bottom,
        );
        if (typingWithReference) {
          // Reserve a complete writing line and the available source lines
          // before using the remaining space for the paper's margins.
          final marginBudget = math.max(
            0.0,
            paperHeight - lineHeight - typingReferenceHeight,
          );
          if (marginBudget < visiblePadding.vertical) {
            final bottom = math.min(visiblePadding.bottom, marginBudget);
            visiblePadding = visiblePadding.copyWith(
              top: marginBudget - bottom,
              bottom: bottom,
            );
          }
        }
        final minimumWritingHeight = visiblePadding.vertical + lineHeight;
        final spaceBelowWriting = math.max(
          0.0,
          paperHeight - minimumWritingHeight - sourceGap,
        );
        const progressHeight = 8.0;
        final completionLabelHeight = scaler.scale(13) * 1.2 + 4;
        final showThoughtAction = canWriteThought && spaceBelowWriting >= 48;
        final showCompleteLabel =
            complete &&
            spaceBelowWriting >=
                (showThoughtAction
                    ? 48 + completionLabelHeight
                    : completionLabelHeight);
        final showCompletion = showThoughtAction || showCompleteLabel;
        final referenceLineSpace =
            scaler.scale(referenceStyle.fontSize!) * referenceStyle.height! +
            sourcePadding.vertical +
            14;
        final referenceBudget = math.min(
          widget.cafeFocus
              ? math.max(referenceLineSpace, paperHeight * .27)
              : math.max(minimumReferenceHeight, paperHeight * .34),
          spaceBelowWriting,
        );
        final referenceHeight = !hasChosenGuide || showInlineGuide || complete
            ? 0.0
            : typingWithReference
            ? typingReferenceHeight
            : referenceFor(
                referenceBudget - sourcePadding.vertical,
                referenceLines,
              );
        final showProgress =
            !complete &&
            (progress?.total ?? 0) > 0 &&
            spaceBelowWriting - referenceHeight >= progressHeight;
        final sceneBudget = math.min(
          scaler.scale(90),
          spaceBelowWriting -
              referenceHeight -
              (showProgress ? progressHeight : 0),
        );
        final scene =
            !widget.cafeFocus &&
                !keyboardVisible &&
                !complete &&
                source != null &&
                sceneBudget >= 54
            ? _contextFor(source)
            : null;
        final showScene =
            scene != null && (scene.hasContext || scene.illustration != null);
        final canCenter =
            !widget.cafeFocus &&
            hasChosenGuide &&
            keyboardVisible &&
            focus.hasFocus &&
            paperHeight / 2 >=
                referenceHeight + lineHeight + visiblePadding.bottom;
        final writingCenter = canCenter
            ? paperHeight / 2 - visiblePadding.top
            : null;
        if (scroll.writingCenter != writingCenter) {
          scroll.writingCenter = writingCenter;
          _centeredLine = null;
        }
        final guide = showInlineGuide
            ? TranscriptionGuidePainter(
                comparison: _comparison!,
                startOffset: start,
                controller: text,
                scroll: scroll,
                fieldKey: fieldRenderKey,
                style: writingTextStyle(
                  style.fontIndex,
                  size: style.fontSize,
                  color: const Color(0xff8b8273).withValues(alpha: .58),
                  useDevelopmentTypeface: style.useDevelopmentTypeface,
                ),
                bottomPadding: visiblePadding.bottom,
                layout: _guideLayout,
              )
            : null;
        scroll.guide = guide;
        final writing = Stack(
          fit: hasChosenGuide ? StackFit.expand : StackFit.loose,
          children: [
            if (style.guides)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: WritingGuides(
                        enabled: true,
                        top: visiblePadding.top,
                        left: padding.left,
                        right: padding.right,
                        lineHeight:
                            MediaQuery.textScalerOf(
                              context,
                            ).scale(style.fontSize) *
                            1.8,
                        scroll: 0,
                        controller: scroll,
                      ),
                    ),
                  ),
                ),
              ),
            RepaintBoundary(
              key: fieldRenderKey,
              child: Padding(
                padding: hasChosenGuide ? visiblePadding : writingMargins,
                child: Semantics(
                  identifier: marking
                      ? 'writing-page-marking'
                      : 'writing-page-body',
                  child: TextSelectionTheme(
                    data: TextSelectionThemeData(
                      selectionColor: const Color(
                        0xffaa833c,
                      ).withValues(alpha: .25),
                      selectionHandleColor: penColors[style.penIndex],
                    ),
                    child: InkReveal(
                      controller: text,
                      focus: focus,
                      enabled: style.penMotion,
                      tabletop: widget.cafeFocus,
                      penKind: widget.cafeFocus ? widget.deskPen : null,
                      strokeStyle: showCafeStrokes ? bodyStyle : null,
                      child: TextField(
                        key: const ValueKey('page-text'),
                        controller: text,
                        scrollController: scroll,
                        scrollPadding: widget.cafeFocus
                            ? EdgeInsets.zero
                            : const EdgeInsets.all(20),
                        focusNode: focus,
                        showCursor: widget.cafeFocus && !marking,
                        readOnly: marking,
                        canRequestFocus: !marking,
                        enableInteractiveSelection: !marking,
                        maxLines: null,
                        minLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        autocorrect: false,
                        enableSuggestions: false,
                        contextMenuBuilder: _selectionMenu,
                        style: bodyStyle,
                        cursorColor: widget.cafeFocus
                            ? penColors[style.penIndex]
                            : brandInk,
                        cursorWidth: 1.2,
                        // Keep the native scroll viewport the height of the
                        // paper, including when the editable has no text.
                        decoration: widget.cafeFocus
                            ? const InputDecoration(
                                isCollapsed: true,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                              )
                            : hasChosenGuide
                            ? null
                            : InputDecoration(
                                hintText:
                                    widget.showFirstWritingHint &&
                                        !focus.hasFocus &&
                                        !marking
                                    ? '여기를 눌러 첫 문장을 써 보세요'
                                    : null,
                                hintMaxLines: 3,
                                hintStyle: writingTextStyle(
                                  style.fontIndex,
                                  size: math.max(16.0, style.fontSize - 3),
                                  color: muted,
                                  useDevelopmentTypeface:
                                      style.useDevelopmentTypeface,
                                ),
                                contentPadding: EdgeInsets.only(
                                  top: visiblePadding.top,
                                  bottom: visiblePadding.bottom,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              left: writingMargins.left,
              right: writingMargins.right,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                excludeFromSemantics: true,
                supportedDevices: const {PointerDeviceKind.touch},
                onTapUp: preciseSelection || focus.hasFocus
                    ? _placeCaret
                    : null,
              ),
            ),
            if (marking && stroke != null)
              Positioned.fill(
                key: ValueKey(tool),
                child: PaperHighlighter(
                  controller: text,
                  scroll: scroll,
                  editable: () => _editable,
                  choice: style.bookDetails.pencil,
                  tool: tool,
                  onStroke: (range) =>
                      stroke(widget.page.id, range.start, range.end),
                ),
              ),
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: padding.left,
              child: _dismissGutter(),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: padding.right,
              child: _dismissGutter(),
            ),
            if (guide != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      key: const ValueKey('transcription-guide'),
                      painter: guide,
                    ),
                  ),
                ),
              ),
            if (widget.originals.any((item) => item.reflection != null))
              Positioned.fill(
                child: NotebookReflection(
                  originals: widget.originals,
                  guided: _guidedSource,
                  controller: text,
                  scroll: scroll,
                  fieldKey: fieldRenderKey,
                  padding: visiblePadding,
                ),
              ),
            if (!widget.cafeFocus)
              Positioned.fill(
                child: WritingPen(
                  controller: text,
                  scroll: scroll,
                  focus: focus,
                  fieldKey: fieldRenderKey,
                  color: penColors[style.penIndex],
                ),
              ),
          ],
        );
        final reference = source == null || referenceHeight <= 0
            ? null
            : SizedBox(
                height: referenceHeight,
                child: TranscriptionReference(
                  key: const ValueKey('transcription-reference'),
                  original: source,
                  onOpen: _composing
                      ? null
                      : widget.cafeFocus
                      ? () => _readCafeReference(source)
                      : _showPageOriginals,
                  onDesk: widget.cafeFocus,
                  comparison: _comparison,
                  sourceOffset: sourceOffset,
                  startOffset: start,
                  endOffset: end,
                  controller: text,
                  style: referenceStyle,
                ),
              );
        final editable = PaperTextZoom(
          enabled: widget.onFontSizeChanged != null && !marking,
          onStart: _startTextZoom,
          onUpdate: _updateTextZoom,
          onEnd: _endTextZoom,
          child: writing,
        );
        final reservedSourceHeight = reference == null
            ? 0.0
            : sourceGap + referenceHeight + sourcePadding.vertical;
        final canWriteOwn =
            widget.cafeFocus &&
            widget.onCafeFreePage != null &&
            active?.id == passages.lastOrNull?.id &&
            end == text.text.length &&
            paperHeight >= minimumWritingHeight + reservedSourceHeight + 57;
        final Widget? sourceBook;
        if (widget.cafeFocus && reference != null) {
          sourceBook = SizedBox(
            key: const ValueKey('cafe-desk-original'),
            height: referenceHeight + sourcePadding.vertical,
            child: CafeDeskBook(
              original: true,
              paper: const Color(0xfff8f2e6),
              child: Padding(padding: sourcePadding, child: reference),
            ),
          );
        } else if (reference != null ||
            showProgress ||
            showCompletion ||
            showScene) {
          sourceBook = Padding(
            padding: writingMargins,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: showCompletion
                    ? const Border(top: BorderSide(color: line))
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showProgress)
                    SizedBox(
                      height: progressHeight,
                      child: Center(
                        child: LinearProgressIndicator(
                          key: const ValueKey('transcription-progress'),
                          value: progress!.matched / progress.total,
                          minHeight: 2,
                          backgroundColor: line,
                          color: brandInk,
                          semanticsLabel: '필사 진행률',
                        ),
                      ),
                    ),
                  ?reference,
                  if (showScene)
                    ConstrainedBox(
                      key: const ValueKey('notebook-passage-scene'),
                      constraints: BoxConstraints(maxHeight: sceneBudget),
                      child: SingleChildScrollView(
                        primary: false,
                        child: TranscriptionSceneNote(
                          scene: scene,
                          showHeading: false,
                        ),
                      ),
                    ),
                  if (showCompletion)
                    TextFieldTapRegion(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (showCompleteLabel)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                '원문을 다 썼어요',
                                key: ValueKey('transcription-complete'),
                                style: TextStyle(
                                  color: _notebookAccent,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          if (showThoughtAction)
                            TextButton(
                              onPressed: marking || _composing
                                  ? null
                                  : _startPersonalWriting,
                              child: const Text('내 생각 쓰기'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        } else {
          sourceBook = null;
        }
        return Padding(
          padding: EdgeInsets.only(
            bottom: math.min(overlap, constraints.maxHeight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: widget.cafeFocus
                    ? CafeDeskBook(
                        key: const ValueKey('cafe-desk-notebook'),
                        paper: paperColors[style.paperIndex],
                        child: editable,
                      )
                    : editable,
              ),
              if (sourceBook != null) ...[
                if (widget.cafeFocus) SizedBox(height: sourceGap),
                sourceBook,
              ],
              if (canWriteOwn)
                ValueListenableBuilder(
                  valueListenable: text,
                  builder: (context, written, _) {
                    final composing =
                        written.isComposingRangeValid &&
                        !written.composing.isCollapsed;
                    final limit = written.text.length;
                    final startAt = start.clamp(0, limit);
                    if (composing ||
                        _comparison?.isComplete(
                              written.text.substring(startAt, limit),
                            ) !=
                            true) {
                      return const SizedBox.shrink();
                    }
                    return Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        key: const ValueKey('cafe-write-own-page'),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xfff6ecd9),
                          foregroundColor: brandInk,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: widget.onCafeFreePage,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('내 글 쓰기'),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

const _notebookAccent = Color(0xff4a5b3d);

class _WritingScrollController extends ScrollController {
  _WritingScrollController({
    required super.initialScrollOffset,
    required this.lastLineExtent,
  });

  final double Function(double pixels, double anchor) lastLineExtent;
  TranscriptionGuidePainter? guide;
  double? writingCenter;
  double Function(double pixels)? layoutOffset;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _WritingScrollPosition(
    controller: this,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
  );
}

class _WritingScrollPosition extends ScrollPositionWithSingleContext {
  _WritingScrollPosition({
    required this.controller,
    required super.physics,
    required super.context,
    required super.initialPixels,
    required super.keepScrollOffset,
    super.oldPosition,
  });

  final _WritingScrollController controller;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    final center = controller.writingCenter;
    final min = center == null
        ? minScrollExtent
        : math.min(minScrollExtent, -center);
    final max = math.max(
      controller.guide?.scrollExtent(pixels) ?? 0,
      center == null
          ? maxScrollExtent
          : math.max(
              maxScrollExtent,
              controller.lastLineExtent(pixels, center),
            ),
    );

    // Resolve the requested position before RenderEditable paints the page.
    final restore = controller.layoutOffset;
    controller.layoutOffset = null;
    final outsideReducedRange =
        hasContentDimensions &&
        ((pixels < min && min > this.minScrollExtent) ||
            (pixels > max && max < this.maxScrollExtent));
    if (restore != null || !hasContentDimensions || outsideReducedRange) {
      final target = (restore?.call(pixels) ?? pixels).clamp(min, max);
      if (target != pixels) correctPixels(target);
    }
    return super.applyContentDimensions(min, max);
  }
}
