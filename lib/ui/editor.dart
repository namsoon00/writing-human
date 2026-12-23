import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import '../cafe/cafe_home.dart';
import '../cafe/cafe_space.dart';
import '../data/model.dart';
import '../source/original_readings.dart';
import '../source/original_scene.dart';
import '../source/transcription_comparison.dart';
import '../source/page_originals.dart';
import 'notebook_reflection.dart';
import 'reflection_ink.dart';
import 'paper.dart';
import 'ink_reveal.dart';
import 'paper_highlighter.dart';
import 'paper_tool.dart';
import 'paper_text_zoom.dart';
import 'paper_selection_menu.dart';
import 'paper_selection_highlight.dart';
import 'paper_keyboard.dart';
import 'writing_pen.dart';
import 'handwriting_strokes.dart';
import 'writing_sound.dart';
import 'pencil_marks.dart';
import 'transcription_reference.dart';
import 'transcription_seal.dart';
import 'transcription_scene_note.dart';
import 'cafe_reading.dart';
import 'transcription_guide.dart';
import 'editable_geometry.dart';
import 'page_originals_panel.dart';
import 'paper_panel.dart';
import 'original_photo.dart';
import 'notebook_photo_panel.dart';
import 'tablet_handwriting.dart';

class PageEditor extends StatefulWidget {
  const PageEditor({
    super.key,
    required this.page,
    required this.onChanged,
    this.onHandwriting,
    this.style = const WritingStyle(),
    this.focusNode,
    this.onEditingState,
    this.showFirstWritingHint = false,
    this.firstTranscription = false,
    this.onFontSizeChanged,
    this.onEraseHighlight,
    this.onHighlight,
    this.paperTool = PaperTool.writing,
    this.keyboardOverlap = 0,
    this.keyboardActive = false,
    this.selectionDock,
    this.cafeFocus = false,
    this.cafeCloseUp = false,
    this.deskPen = CafeDeskPen.fountain,
    this.onCafeFreePage,
    this.onFindOriginal,
    this.canReviewPhoto,
    this.originals = const [],
    this.guidedOriginal,
    this.reveal,
    this.startAtTopRequest,
    this.savedThought,
  });
  final FocusNode? focusNode;
  final bool showFirstWritingHint, firstTranscription, cafeFocus, cafeCloseUp;
  final CafeDeskPen deskPen;
  final VoidCallback? onFindOriginal, onCafeFreePage;
  final Future<bool> Function()? canReviewPhoto;
  final ValueChanged<double>? onFontSizeChanged;
  final void Function(bool focused, bool composing)? onEditingState;
  final WritingPage page;
  final WritingStyle style;
  final void Function(String, String, int, int, double) onChanged;
  final void Function(String, String, int, int, double, HandwritingSample)?
  onHandwriting;
  final void Function(String, int, int)? onEraseHighlight, onHighlight;
  final PaperTool paperTool;
  final List<RegisteredOriginal> originals;
  final RegisteredOriginal? guidedOriginal;
  final double keyboardOverlap;
  final bool keyboardActive;
  final PaperSelectionDock? selectionDock;
  final ({int offset, int request})? reveal;
  final int? startAtTopRequest;
  final String? savedThought;
  @override
  State<PageEditor> createState() => _PageEditorState();
}

class _PageEditorState extends State<PageEditor> with WidgetsBindingObserver {
  late final PencilTextController text;
  late final _WritingScrollController scroll;
  late final _WritingScrollController _savedThoughtScroll;
  _WritingScrollController get _paperScroll =>
      widget.savedThought == null ? scroll : _savedThoughtScroll;
  late TextEditingValue _observedText;
  PaperSound? _sound;
  final _guideLayout = TextPainter();
  final _sealSurface = GlobalKey();
  TranscriptionComparison? _comparison;
  Object? _comparisonKey;
  TranscriptionComparison? _progressComparison;
  Object? _progressKey;
  TranscriptionProgress? _progress;
  (String, String, int?, int?)? _sceneKey;
  OriginalScene? _scene;
  bool _openingPhoto = false;
  HandwritingSample? _pendingHandwriting;
  List<TranscriptionSeal> _seals = const [];

  void _updateSeals(
    List<PagePassage> passages,
    PagePassage? active,
    TranscriptionProgress? activeProgress,
  ) {
    if (_composing) return;
    _seals = const [];
    if (widget.cafeFocus || widget.savedThought != null) return;
    final tail = passages.lastOrNull;
    final original = tail == null ? null : passageOriginal(tail);
    if (tail == null ||
        tail.referenceOnly ||
        original == null ||
        !original.canTranscribe ||
        original.usesPhotoGuide) {
      return;
    }
    final written = text.text.substring(tail.start).trimRight();
    if (written.isEmpty) return;
    final progress = tail.id == active?.id
        ? activeProgress
        : TranscriptionComparison(
            original,
            sourceOffset: tail.sourceOffset,
          ).progressFor(written);
    final end = tail.start + written.length;
    if (progress != null && progress.complete) {
      final boundary = progress.writingEnd.clamp(0, written.length);
      final afterSource = written.substring(boundary);
      final ownWords = afterSource.trimLeft();
      final hasOwnWords = ownWords.isNotEmpty;
      final gap = afterSource.substring(
        0,
        afterSource.length - ownWords.length,
      );
      final separate = gap.split('\n').length > 2;
      _seals = [
        (
          kind: TranscriptionSealKind.complete,
          end: hasOwnWords && separate
              ? tail.start + written.substring(0, boundary).trimRight().length
              : end,
          besideReflection: hasOwnWords && !separate,
        ),
        if (hasOwnWords)
          (
            kind: TranscriptionSealKind.reflection,
            end: end,
            besideReflection: false,
          ),
      ];
    } else if (widget.firstTranscription) {
      _seals = [
        (kind: TranscriptionSealKind.first, end: end, besideReflection: false),
      ];
    }
  }

  OriginalScene? _contextFor(RegisteredOriginal original) {
    if (original.photoId != null) return null;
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
      source?.citation,
      source?.writingRange,
      source?.usesPhotoGuide,
      sourceOffset,
      passage?.referenceOnly,
    );
    if (_comparisonKey == key) return;
    _comparisonKey = key;
    _comparison =
        source?.canTranscribe == true &&
            source?.usesPhotoGuide != true &&
            passage?.referenceOnly != true
        ? TranscriptionComparison(source!, sourceOffset: sourceOffset)
        : null;
  }

  TranscriptionProgress? _notebookProgress(
    PagePassage? passage,
    RegisteredOriginal? source,
    int end,
  ) {
    if (passage == null ||
        passage.referenceOnly ||
        (source?.canTranscribe != true || source?.usesPhotoGuide == true)) {
      return null;
    }
    final key = (
      passage.id,
      source!.text,
      source.citation,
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

  Future<void> _showPageOriginals() async {
    if (_composing) return;
    dismissPaperKeyboard(
      focusNode: focus,
      controller: text,
      dismissUnfocused: true,
    );
    await Navigator.of(context).push<void>(
      paperSheetRoute(
        (_) => PageOriginalsPanel(
          passages: _passages,
          style: widget.style,
          selectedId: _activePassage?.id,
        ),
      ),
    );
  }

  Future<void> _openWritingPhoto(RegisteredOriginal source) => _openPagePhoto(
    source.photoId!,
    region: source.photoRegion,
    original: source,
  );

  Future<void> _openPagePhoto(
    String photoId, {
    List<double>? region,
    RegisteredOriginal? original,
  }) async {
    if (_openingPhoto ||
        _composing ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _openingPhoto = true;
    try {
      if (await widget.canReviewPhoto?.call() == false ||
          !mounted ||
          _composing ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final mobile =
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android;
      final resumeInput =
          focus.hasFocus &&
          (kIsWeb ||
              !mobile ||
              widget.keyboardActive ||
              widget.keyboardOverlap > 0);
      _editable?.hideToolbar();
      dismissPaperKeyboard(
        focusNode: focus,
        controller: text,
        dismissUnfocused: true,
      );
      await showOriginalPhoto(
        context,
        photoId,
        color: originalPanelColor,
        region: region,
        original: original,
        backLabel: widget.cafeFocus ? '필사 노트' : '쓰던 쪽',
      );
      if (mounted && resumeInput && ModalRoute.isCurrentOf(context) == true) {
        _editable?.requestKeyboard();
      }
    } finally {
      _openingPhoto = false;
    }
  }

  Future<void> _openHandwriting({bool saved = false}) async {
    if (_openingPhoto ||
        _composing ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _openingPhoto = true;
    try {
      if (await widget.canReviewPhoto?.call() == false ||
          !mounted ||
          _composing ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final value = text.value;
      final selection =
          value.selection.isValid && value.selection.end <= value.text.length
          ? value.selection
          : TextSelection.collapsed(offset: value.text.length);
      _editable?.hideToolbar();
      dismissPaperKeyboard(
        focusNode: focus,
        controller: text,
        dismissUnfocused: true,
      );
      if (saved) {
        await Navigator.of(context).push<void>(
          paperPanelRoute(
            (_) => SavedHandwritingPanel(samples: widget.page.handwriting),
          ),
        );
        return;
      }
      final contextStart = math.max(0, selection.start - 40);
      final passage = passageAt(_passages, selection.start);
      final source = passage == null ? null : passageOriginal(passage);
      final point = passage?.comparisonStartAt(selection.start);
      final remainder = source == null || !source.canTranscribe || point == null
          ? null
          : TranscriptionComparison(
              source,
              sourceOffset: point.source,
            ).remainderFor(
              value.text.substring(point.writing, selection.start),
            );
      final sample = await Navigator.of(context).push<HandwritingSample>(
        paperPanelRoute(
          (_) => TabletHandwritingPanel(
            color: widget.style.penIndex,
            preContext: value.text.substring(contextStart, selection.start),
            original: remainder,
          ),
        ),
      );
      if (!mounted ||
          sample == null ||
          _composing ||
          text.text != value.text ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final updated = value.text.replaceRange(
        selection.start,
        selection.end,
        sample.text,
      );
      _pendingHandwriting = sample;
      text.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(
          offset: selection.start + sample.text.length,
        ),
      );
      if (_pendingHandwriting != null) _save();
    } finally {
      _openingPhoto = false;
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
      inkRuns: p.rememberInk(widget.style.ink).inkRuns,
      ink: widget.style.ink,
      annotatedSelection: TextSelection(
        baseOffset: p.base,
        extentOffset: p.extent,
      ),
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
    _savedThoughtScroll = _WritingScrollController(
      initialScrollOffset: initialOffset,
      lastLineExtent: _lastLineExtent,
    );
    _prepareReveal();
    _updateSound();
    _observedText = text.value;
    text.addListener(_textChanged);
    scroll.addListener(_save);
    _savedThoughtScroll.addListener(_save);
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
    text.ink = widget.style.ink;
    text.inkRuns = widget.page.rememberInk(text.ink).inkRuns;
    text.annotatedSelection = TextSelection(
      baseOffset: widget.page.base,
      extentOffset: widget.page.extent,
    );
    text.choice = widget.style.bookDetails.pencil;
    text.showComposingUnderline = !widget.cafeFocus;
    if (oldWidget.style.writingSound != widget.style.writingSound ||
        oldWidget.style.writingSoundVolume != widget.style.writingSoundVolume) {
      _updateSound();
    }
    if ((oldWidget.savedThought == null) != (widget.savedThought == null)) {
      final previousScroll = oldWidget.savedThought == null
          ? scroll
          : _savedThoughtScroll;
      final offset = previousScroll.hasClients
          ? math.max(0.0, previousScroll.offset)
          : widget.page.scroll;
      _paperScroll.layoutOffset = (_) => offset;
      _markEditableForLayout();
    }
    if (widget.reveal != null && widget.reveal != oldWidget.reveal) {
      _prepareReveal();
    } else if (widget.startAtTopRequest != oldWidget.startAtTopRequest &&
        !focus.hasFocus) {
      final offset = widget.startAtTopRequest == null
          ? widget.page.scroll
          : 0.0;
      _paperScroll.layoutOffset = (_) => offset;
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
    if (widget.savedThought != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.reveal != reveal || focus.hasFocus) return;
        final editable = _editable?.renderEditable;
        if (editable == null || !_savedThoughtScroll.hasClients) return;
        final viewport = RenderAbstractViewport.maybeOf(editable);
        if (viewport == null) return;
        final caret = editable.getLocalRectForCaret(
          TextPosition(offset: reveal.offset.clamp(0, text.text.length)),
        );
        final offset = viewport.getOffsetToReveal(editable, 0, rect: caret);
        _savedThoughtScroll.jumpTo(
          (offset.offset - 16).clamp(
            0.0,
            _savedThoughtScroll.position.maxScrollExtent,
          ),
        );
      });
      return;
    }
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
      if (_guidedSource != null) setState(() {});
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
    final offset = _paperScroll.hasClients
        ? _paperScroll.offset.clamp(0.0, _paperScroll.position.maxScrollExtent)
        : 0.0;
    final sample = _pendingHandwriting;
    _pendingHandwriting = null;
    if (sample != null && widget.onHandwriting != null) {
      widget.onHandwriting!(
        widget.page.id,
        value.text,
        value.selection.baseOffset,
        value.selection.extentOffset,
        offset,
        sample,
      );
    } else {
      widget.onChanged(
        widget.page.id,
        value.text,
        value.selection.baseOffset,
        value.selection.extentOffset,
        offset,
      );
    }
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
    final selectAll =
        native[ContextMenuButtonType.selectAll] ??
        (!selection.isCollapsed &&
                (selection.start != 0 || selection.end != value.text.length)
            ? ContextMenuButtonItem(
                type: ContextMenuButtonType.selectAll,
                onPressed: () {
                  if (text.value != value) return;
                  state.selectAll(SelectionChangedCause.toolbar);
                },
              )
            : null);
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
      dock: widget.selectionDock,
      keyboardActive: widget.keyboardActive,
    );
  }

  void _dismissKeyboard() {
    if (_composing) return;
    dismissPaperKeyboard(
      focusNode: focus,
      controller: text,
      dismissUnfocused: true,
    );
  }

  void _startWritingOnBlankPaper() {
    if (text.text.isEmpty && !_composing) _editable?.requestKeyboard();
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
    dismissPaperKeyboard(
      focusNode: focus,
      controller: text,
      dismissUnfocused: true,
    );
    await showCafeOriginal(
      context,
      title: '원문',
      original: source,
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

  Offset? _touchCaretPoint;

  void _trackCaretPoint(PointerDownEvent event) {
    _touchCaretPoint = event.kind == PointerDeviceKind.touch
        ? event.position
        : null;
  }

  // TextField calls onTap only for a successful single tap. Its own gesture
  // recognizers remain responsible for double taps, long presses and handles.
  void _placeCaret() {
    final point = _touchCaretPoint;
    _touchCaretPoint = null;
    final editor = _editable;
    if (point == null ||
        editor == null ||
        _composing ||
        !text.selection.isCollapsed ||
        widget.paperTool != PaperTool.writing) {
      return;
    }
    final render = editor.renderEditable;
    final position = render.getPositionForPoint(point);
    if (text.selection ==
        TextSelection.collapsed(
          offset: position.offset,
          affinity: position.affinity,
        )) {
      return;
    }
    editor.hideToolbar(false);
    render.selectPositionAt(from: point, cause: SelectionChangedCause.tap);
  }

  bool _isBlankPaperTap(PointerDownEvent event) {
    if (_composing) return true;
    final render = _editable?.renderEditable;
    if (render == null || !render.hasSize) return false;
    final lastLine = render.getLocalRectForCaret(
      TextPosition(offset: text.text.length),
    );
    return render.globalToLocal(event.position).dy >
        lastLine.bottom +
            math.max(4.0, (render.preferredLineHeight - lastLine.height) / 2);
  }

  void _placeBlankCaret(TapUpDetails details) {
    final editor = _editable;
    if (editor == null || _composing) return;
    final render = editor.renderEditable;
    final lastLine = render.getLocalRectForCaret(
      TextPosition(offset: text.text.length),
    );
    editor.hideToolbar();
    render.selectPositionAt(
      from: render.localToGlobal(lastLine.center),
      cause: SelectionChangedCause.tap,
    );
    editor.requestKeyboard();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _closeSound();
    text.removeListener(_textChanged);
    scroll.removeListener(_save);
    _savedThoughtScroll.removeListener(_save);
    text.dispose();
    scroll.dispose();
    _savedThoughtScroll.dispose();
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
    final bodyStyle = writingInkStyle(style);
    final tool = widget.paperTool;
    final marking = tool != PaperTool.writing;
    final showCafeStrokes =
        style.useDevelopmentTypeface &&
        !marking &&
        (widget.cafeFocus || CafeEditorial.isDailyRecord(widget.page.recordId));
    final stroke = tool == PaperTool.eraser
        ? widget.onEraseHighlight
        : widget.onHighlight;
    return LayoutBuilder(
      builder: (context, constraints) {
        final deskPadding = widget.cafeFocus
            ? cafePageWritingPadding(
                constraints.biggest,
                closeUp: widget.cafeCloseUp,
              )
            : null;
        final deskFoot = deskPadding == null ? 0.0 : deskPadding.bottom - 12;
        final overlap = widget.keyboardOverlap + deskFoot;
        final paperHeight = math.max(0.0, constraints.maxHeight - overlap);
        final scaler = MediaQuery.textScalerOf(context);
        final savedThought = widget.savedThought;
        final padding =
            deskPadding?.copyWith(bottom: 12) ??
            writingPagePadding(constraints.biggest);
        final writingMargins = EdgeInsets.only(
          left: padding.left,
          right: padding.right,
        );
        final passages = _passages;
        final value = text.value;
        final keyboardVisible =
            widget.keyboardActive ||
            widget.keyboardOverlap > 0 ||
            MediaQuery.viewInsetsOf(context).bottom > 0;
        final onPaper =
            !widget.cafeFocus && savedThought == null && !keyboardVisible;
        // The guide is painted after the last written character. Moving a
        // selection must not rewind the text or its manual resume point.
        final tail = passages.lastOrNull;
        final tailSource = onPaper && tail != null && !tail.referenceOnly
            ? passageOriginal(tail)
            : null;
        final followEnd =
            tailSource != null &&
            tailSource.canTranscribe &&
            !tailSource.usesPhotoGuide;
        final caret = followEnd
            ? value.text.length
            : _composing
            ? value.composing.start
            : value.selection.extentOffset.clamp(0, value.text.length);
        final active = followEnd ? tail : passageAt(passages, caret);
        final source = followEnd
            ? tailSource
            : active == null
            ? null
            : passageOriginal(active);
        final startOnBlankPaper =
            widget.cafeFocus &&
            !marking &&
            savedThought == null &&
            value.text.isEmpty;
        final point = active?.comparisonStartAt(caret);
        final sourceOffset = point?.source ?? 0;
        _updateComparison(active, source, sourceOffset);
        final start = point?.writing ?? 0;
        final end = active == null
            ? text.text.length
            : passageEnd(passages, active, text.text.length);
        final progress = _notebookProgress(active, source, end);
        final complete = progress?.complete == true;
        _updateSeals(passages, active, progress);
        final photoGuide = source?.usesPhotoGuide == true;
        final hasChosenGuide = source?.canTranscribe == true || photoGuide;
        final showInlineGuide = followEnd && !complete;
        final referenceStyle = writingTextStyle(
          style.fontIndex,
          size: (style.fontSize * .8).clamp(14, 22),
          color: ink,
          useDevelopmentTypeface: style.useDevelopmentTypeface,
        ).copyWith(height: 1.35);
        final lineHeight = scaler.scale(style.fontSize) * 1.8;
        const minimumReferenceHeight = kMinInteractiveDimension;
        final sourceWidth = constraints.maxWidth - writingMargins.horizontal;
        text.wrapWidth = math.max(0, sourceWidth - writingCaretGutter);
        final quote = source == null
            ? null
            : originalHangulReading(
                source.text
                    .substring(
                      source.writingRange?.start ?? 0,
                      source.writingRange?.end,
                    )
                    .trimLeft(),
                source.citation,
              );
        final referenceLines = keyboardVisible ? 3 : 4;
        double referenceFor(double height, int lines) =>
            TranscriptionReference.heightForText(
              style: referenceStyle,
              scaler: scaler,
              maxLines: lines,
              minimumHeight: minimumReferenceHeight,
              availableHeight: math.max(0, height),
              // Longer originals use the full scroll viewport without
              // laying out the whole passage to size the panel.
              text: (quote?.length ?? 0) <= 300 ? quote : null,
              width: sourceWidth,
            );

        final typingWithReference =
            keyboardVisible && hasChosenGuide && !complete;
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
          bottom: savedThought != null
              ? 0
              : widget.keyboardOverlap > 0
              ? 12
              : padding.bottom,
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
          paperHeight - minimumWritingHeight,
        );
        const progressHeight = 8.0;
        final referenceBudget = math.min(
          math.max(minimumReferenceHeight, paperHeight * .34),
          spaceBelowWriting,
        );
        final referenceHeight = photoGuide
            ? math.min(
                spaceBelowWriting,
                math.min(keyboardVisible ? 110.0 : 152.0, paperHeight * .32),
              )
            : !hasChosenGuide || showInlineGuide || complete
            ? 0.0
            : typingWithReference
            ? typingReferenceHeight
            : referenceFor(referenceBudget, referenceLines);
        final showProgress =
            !complete &&
            (progress?.total ?? 0) > 0 &&
            spaceBelowWriting - referenceHeight >= progressHeight;
        final spaceForScene =
            spaceBelowWriting -
            referenceHeight -
            (showProgress ? progressHeight : 0);
        final scene =
            !keyboardVisible &&
                !_composing &&
                !complete &&
                source != null &&
                !photoGuide &&
                spaceForScene >= 54
            ? _contextFor(source)
            : null;
        final showScene =
            scene != null && (scene.hasContext || scene.illustration != null);
        final hasSceneContext = scene?.hasContext == true;
        final sceneGap = hasSceneContext ? 10.0 : 0.0;
        final sceneBudget = math.min(
          scaler.scale(hasSceneContext ? 108 : 90) + sceneGap,
          spaceForScene,
        );
        final canCenter =
            !widget.cafeFocus &&
            savedThought == null &&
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
                startsAtManualPosition:
                    point != null && point == active?.resume,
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
          fit: hasChosenGuide && savedThought == null
              ? StackFit.expand
              : StackFit.loose,
          children: [
            if (style.guides && savedThought == null)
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
            if (!marking)
              Positioned.fill(
                child: PaperSelectionHighlight(
                  controller: text,
                  scroll: scroll,
                  focus: focus,
                  fieldKey: fieldRenderKey,
                ),
              ),
            RepaintBoundary(
              key: fieldRenderKey,
              child: Padding(
                padding: hasChosenGuide || widget.cafeFocus
                    ? visiblePadding
                    : writingMargins,
                child: Semantics(
                  identifier: marking
                      ? 'writing-page-marking'
                      : 'writing-page-body',
                  child: TextSelectionTheme(
                    data: TextSelectionThemeData(
                      selectionColor: Colors.transparent,
                      selectionHandleColor: brandInk,
                    ),
                    child: InkReveal(
                      controller: text,
                      focus: focus,
                      enabled: style.penMotion,
                      tabletop: widget.cafeFocus,
                      penKind: widget.cafeFocus ? widget.deskPen : null,
                      strokeStyle: showCafeStrokes ? bodyStyle : null,
                      child: Listener(
                        onPointerDown: _trackCaretPoint,
                        onPointerCancel: (_) => _touchCaretPoint = null,
                        child: TextField(
                          key: const ValueKey('page-text'),
                          onTap: _placeCaret,
                          dragStartBehavior: DragStartBehavior.down,
                          selectionWidthStyle: ui.BoxWidthStyle.tight,
                          selectionHeightStyle: ui.BoxHeightStyle.tight,
                          magnifierConfiguration:
                              TextMagnifierConfiguration.disabled,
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
                          expands: savedThought == null,
                          textAlignVertical: TextAlignVertical.top,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          autocorrect: false,
                          enableSuggestions: false,
                          contextMenuBuilder: _selectionMenu,
                          style: bodyStyle,
                          strutStyle: writingStrutStyle(bodyStyle),
                          cursorColor: widget.cafeFocus
                              ? penColors[style.penIndex]
                              : brandInk,
                          cursorWidth: writingCaretWidth,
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
                                  // The paper margins also position the read-only
                                  // neighbour. Desktop density shifts this input
                                  // four pixels above those margins by default.
                                  visualDensity: VisualDensity.standard,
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
            ),
            if (!marking)
              Positioned.fill(
                left: writingMargins.left,
                right: writingMargins.right,
                child: _WritingTouchRegion(
                  scroll: kIsWeb && savedThought == null ? scroll : null,
                  acceptsTap: _isBlankPaperTap,
                  onTapUp: _placeBlankCaret,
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
            if (!startOnBlankPaper) ...[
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
            ],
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
            if (_seals.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: _sealSurface,
                    painter: TranscriptionSealPainter(
                      seals: _seals,
                      textLength: value.text.length,
                      surfaceKey: _sealSurface,
                      fieldKey: fieldRenderKey,
                      scroll: scroll,
                      overlapsGuide: guide?.overlaps,
                    ),
                  ),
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
                child: photoGuide
                    ? _WritingPhotoReference(
                        id: source.photoId!,
                        region: source.photoRegion,
                        onOpen: _composing
                            ? null
                            : () => _openWritingPhoto(source),
                      )
                    : TranscriptionReference(
                        key: const ValueKey('transcription-reference'),
                        original: source,
                        onDesk: widget.cafeFocus,
                        onOpen: _composing
                            ? null
                            : widget.cafeFocus
                            ? () => _readCafeReference(source)
                            : _showPageOriginals,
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
        final reservedSourceHeight =
            referenceHeight +
            (showScene ? sceneBudget : 0) +
            (showProgress ? progressHeight : 0);
        double? compactWritingHeight;
        final cafeReference = widget.cafeFocus && reference != null;
        if (cafeReference) {
          final available = math.max(0.0, paperHeight - reservedSourceHeight);
          final lines = math.max(1, (available / lineHeight).ceil());
          final painter = TextPainter(
            text: TextSpan(
              text: text.displayText(context, bodyStyle),
              style: bodyStyle,
            ),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: lines,
          )..layout(maxWidth: math.max(1.0, text.wrapWidth));
          // Preserve a broad writing area on the full-page notebook even
          // before the first line, and keep the original visible below it.
          final afterText = lineHeight;
          final minimum = math.min(
            available,
            math.max(
              minimumWritingHeight + afterText,
              available * (keyboardVisible ? .64 : .72),
            ),
          );
          compactWritingHeight =
              (painter.height + afterText + visiblePadding.vertical).clamp(
                minimum,
                available,
              );
          painter.dispose();
        }
        final canWriteOwn =
            widget.cafeFocus &&
            widget.onCafeFreePage != null &&
            active?.id == passages.lastOrNull?.id &&
            end == text.text.length &&
            paperHeight >= minimumWritingHeight + reservedSourceHeight + 57;
        final canReviewOriginal =
            widget.cafeFocus &&
            source != null &&
            complete &&
            !keyboardVisible &&
            spaceBelowWriting >= kMinInteractiveDimension;
        final Widget? sourceBook;
        if (reference != null || showProgress || showScene) {
          sourceBook = Padding(
            key: widget.cafeFocus ? const ValueKey('cafe-desk-original') : null,
            padding: writingMargins,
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
                      child: Padding(
                        padding: EdgeInsets.only(top: sceneGap),
                        child: TranscriptionSceneNote(
                          scene: scene,
                          heading: '글의 상황',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        } else {
          sourceBook = null;
        }
        final notebookPhoto = widget.page.notebookPhoto;
        final notebookPhotoHeight =
            notebookPhoto == null || keyboardVisible || _composing
            ? 0.0
            : math.min(
                paperHeight * (value.text.trim().isEmpty ? .67 : .38),
                math.max(0.0, spaceBelowWriting - reservedSourceHeight),
              );
        final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
        final canOpenHandwriting =
            widget.onHandwriting != null &&
            !keyboardVisible &&
            !marking &&
            savedThought == null &&
            (tablet || widget.page.handwriting.isNotEmpty);
        final handwritingControls = Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.page.handwriting.isNotEmpty)
              TextButton.icon(
                onPressed: () => _openHandwriting(saved: true),
                icon: const Icon(Icons.history_edu_outlined, size: 18),
                label: const Text('내 손글씨'),
              ),
            if (tablet)
              TextButton.icon(
                key: const ValueKey('tablet-handwriting'),
                onPressed: () => _openHandwriting(),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('손글씨 쓰기'),
              ),
          ],
        );
        final paper = Padding(
          padding: EdgeInsets.only(
            bottom: math.min(overlap, constraints.maxHeight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canOpenHandwriting && padding.top < 48)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding.left),
                  child: handwritingControls,
                ),
              Flexible(
                fit: compactWritingHeight == null
                    ? FlexFit.tight
                    : FlexFit.loose,
                child: savedThought == null
                    ? SizedBox(
                        key: widget.cafeFocus
                            ? const ValueKey('cafe-desk-notebook')
                            : null,
                        height: compactWritingHeight,
                        child: editable,
                      )
                    : CustomPaint(
                        painter: WritingGuides(
                          enabled: style.guides,
                          top: visiblePadding.top,
                          left: padding.left,
                          right: padding.right,
                          lineHeight: lineHeight,
                          scroll: 0,
                          controller: _savedThoughtScroll,
                        ),
                        child: SingleChildScrollView(
                          key: const ValueKey('writing-with-saved-thought'),
                          controller: _savedThoughtScroll,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              editable,
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  writingMargins.left + 8,
                                  lineHeight * .65,
                                  writingMargins.right,
                                  lineHeight,
                                ),
                                child: Text(
                                  savedThought,
                                  style: reflectionHandwriting.copyWith(
                                    fontSize: style.fontSize,
                                    height: 1.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
              if (notebookPhoto != null && notebookPhotoHeight >= 90)
                Padding(
                  padding: writingMargins,
                  child: NotebookPhotoPanel(
                    photo: notebookPhoto,
                    height: notebookPhotoHeight,
                    onOpen: () => _openPagePhoto(notebookPhoto.photoId),
                  ),
                ),
              if (notebookPhoto != null &&
                  notebookPhotoHeight < 90 &&
                  !keyboardVisible &&
                  !_composing &&
                  spaceBelowWriting - reservedSourceHeight >= 48)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    key: const ValueKey('notebook-open-original-photo'),
                    onPressed: () => _openPagePhoto(notebookPhoto.photoId),
                    icon: const Icon(Icons.photo_outlined, size: 16),
                    label: const Text('원본 사진'),
                  ),
                ),
              ?sourceBook,
              if (canWriteOwn || canReviewOriginal)
                ValueListenableBuilder(
                  valueListenable: text,
                  builder: (context, written, _) {
                    final composing =
                        written.isComposingRangeValid &&
                        !written.composing.isCollapsed;
                    final limit = written.text.length;
                    final startAt = start.clamp(0, limit);
                    if (composing) return const SizedBox.shrink();
                    final showOwn =
                        canWriteOwn &&
                        _comparison?.isComplete(
                              written.text.substring(startAt, limit),
                            ) ==
                            true;
                    return Wrap(
                      alignment: canReviewOriginal
                          ? WrapAlignment.spaceBetween
                          : WrapAlignment.end,
                      children: [
                        if (canReviewOriginal)
                          TextButton(
                            key: const ValueKey('cafe-review-original'),
                            onPressed: () => _readCafeReference(source),
                            child: const Text('이 원문 보기'),
                          ),
                        if (showOwn)
                          TextButton.icon(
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
                      ],
                    );
                  },
                ),
            ],
          ),
        );
        return GestureDetector(
          behavior: startOnBlankPaper
              ? HitTestBehavior.opaque
              : HitTestBehavior.deferToChild,
          excludeFromSemantics: true,
          onTap: startOnBlankPaper ? _startWritingOnBlankPaper : null,
          child: canOpenHandwriting && padding.top >= 48
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    paper,
                    Positioned(
                      top: padding.top - 48,
                      left: padding.left,
                      right: padding.right,
                      height: 48,
                      child: handwritingControls,
                    ),
                  ],
                )
              : paper,
        );
      },
    );
  }
}

// A vertical finger drag must win before the desktop web TextField can
// treat it as range selection. Taps, mouse selection and long presses
// still compete through Flutter's usual gesture arena.
class _WritingTouchRegion extends StatefulWidget {
  const _WritingTouchRegion({
    required this.scroll,
    required this.acceptsTap,
    required this.onTapUp,
  });

  final ScrollController? scroll;
  final bool Function(PointerDownEvent) acceptsTap;
  final GestureTapUpCallback onTapUp;

  @override
  State<_WritingTouchRegion> createState() => _WritingTouchRegionState();
}

class _WritingTouchRegionState extends State<_WritingTouchRegion> {
  Drag? _drag;

  void _startDrag(DragStartDetails details) {
    final controller = widget.scroll;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    if (!position.physics.shouldAcceptUserOffset(position)) return;
    _drag = position.drag(details, () => _drag = null);
  }

  @override
  void dispose() {
    _drag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    gestures: {
      _BlankPaperTapRecognizer:
          GestureRecognizerFactoryWithHandlers<_BlankPaperTapRecognizer>(
            _BlankPaperTapRecognizer.new,
            (recognizer) => recognizer
              ..acceptsTap = widget.acceptsTap
              ..onTapUp = widget.onTapUp,
          ),
      if (widget.scroll != null)
        _WritingVerticalDrag:
            GestureRecognizerFactoryWithHandlers<_WritingVerticalDrag>(
              _WritingVerticalDrag.new,
              (recognizer) => recognizer
                ..onlyAcceptDragOnThreshold = true
                ..dragStartBehavior = DragStartBehavior.down
                ..onStart = _startDrag
                ..onUpdate = (details) {
                  _drag?.update(details);
                }
                ..onEnd = (details) {
                  _drag?.end(details);
                }
                ..onCancel = () {
                  _drag?.cancel();
                },
            ),
    },
  );
}

// Leave taps on printed words to TextField, including consecutive taps.
// Empty paper and an unfinished composition only need the single-tap behavior.
class _BlankPaperTapRecognizer extends TapGestureRecognizer {
  _BlankPaperTapRecognizer()
    : super(supportedDevices: const {PointerDeviceKind.touch});

  late bool Function(PointerDownEvent) acceptsTap;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      super.isPointerAllowed(event) && acceptsTap(event);

  @override
  void handleNonAllowedPointer(PointerDownEvent event) {
    // Text touches are outside this recognizer's gesture region. Do not
    // resolve a previous blank tap's arena when a pointer ID is reused.
    if (acceptsTap(event)) super.handleNonAllowedPointer(event);
  }
}

class _WritingVerticalDrag extends VerticalDragGestureRecognizer {
  _WritingVerticalDrag()
    : super(supportedDevices: const {PointerDeviceKind.touch});

  double _horizontalTravel = 0;

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) _horizontalTravel += event.delta.dx;
    super.handleEvent(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? touchSlop,
  ) {
    final verticalTravel = globalDistanceMoved.abs();
    return verticalTravel > 6 && verticalTravel > _horizontalTravel.abs();
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _horizontalTravel = 0;
    super.didStopTrackingLastPointer(pointer);
  }
}

class _WritingPhotoReference extends StatelessWidget {
  const _WritingPhotoReference({
    required this.id,
    required this.region,
    required this.onOpen,
  });

  final String id;
  final List<double>? region;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => TextFieldTapRegion(
    child: Semantics(
      key: const ValueKey('writing-photo-open'),
      label: '사진 크게 보기',
      button: true,
      enabled: onOpen != null,
      onTap: onOpen,
      excludeSemantics: true,
      child: Tooltip(
        message: '사진 크게 보기',
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onOpen,
          child: Stack(
            fit: StackFit.expand,
            children: [
              OriginalPhoto(
                key: const ValueKey('writing-photo-reference'),
                id: id,
                region: region,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: paper,
                      border: Border.all(color: line),
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.zoom_in,
                        size: 18,
                        color: onOpen == null ? muted : brandInk,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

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
