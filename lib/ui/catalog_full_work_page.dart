import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/library_controller.dart';
import '../data/model.dart' show PencilMark, ShelfSourceBook;
import '../source/catalog_bookmark.dart';
import '../source/catalog_full_work.dart';
import '../source/catalog_passage_position.dart';
import 'cafe_reading.dart';
import 'catalog_reading_layout.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'paper_passage_underline.dart';
import 'paper_selection_menu.dart';
import 'work_illustration.dart';

typedef CatalogEditionControls =
    Widget Function(bool enabled, VoidCallback beforeSwitch);

class CatalogFullWorkPage extends StatefulWidget {
  const CatalogFullWorkPage({
    super.key,
    required this.title,
    required this.author,
    required this.work,
    this.bookmarks = const CatalogBookmarkStore(),
    this.openingPassage,
    this.onCollect,
    this.onTranscribe,
    this.onPlaceOnDesk,
    this.allowUnderline = false,
    this.collectLabel = '원문만 담기',
    this.placeOnDeskLabel = '책상에 펼치기',
    this.backLabel = '읽던 대목으로 돌아가기',
    this.cafeCover,
    this.editionControls,
    this.shelf,
    this.catalogKey,
  });

  final String title, author, collectLabel, placeOnDeskLabel, backLabel;
  final int? cafeCover;
  final bool allowUnderline;
  final CatalogFullWork work;
  final CatalogEditionControls? editionControls;
  final CatalogBookmarkStore bookmarks;
  final CatalogOpeningPassage? openingPassage;
  final CatalogShelfLink? shelf;
  final String? catalogKey;
  final Future<bool?> Function(String text, String citation)? onCollect,
      onTranscribe,
      onPlaceOnDesk;

  @override
  State<CatalogFullWorkPage> createState() => _CatalogFullWorkPageState();
}

typedef CatalogShelfLink = ({LibraryController owner, ShelfSourceBook book});

Widget catalogEditionReader({
  required CatalogFullWork initial,
  required CatalogFullWork? alternate,
  required Widget Function(CatalogFullWork, CatalogEditionControls?) reader,
  CatalogShelfLink? shelf,
  ValueChanged<CatalogFullWork>? onEditionChanged,
  bool useShelfEdition = true,
}) {
  if (alternate == null || alternate.bookmarkKey == initial.bookmarkKey) {
    return reader(initial, null);
  }
  final saved = shelf?.owner.library.sourceBooks
      .where((book) => book.key == shelf.book.key)
      .firstOrNull;
  final preferAlternate =
      useShelfEdition && saved?.edition == alternate.bookmarkKey.toString();
  return CatalogEditionReader(
    initial: preferAlternate ? alternate : initial,
    alternate: preferAlternate ? initial : alternate,
    reader: (work, controls) => reader(work, controls),
    onEditionChanged: (work) {
      if (shelf != null) {
        shelf.owner.rememberShelfSourceEdition(
          shelf.book.key,
          work.bookmarkKey.toString(),
        );
      }
      onEditionChanged?.call(work);
    },
  );
}

/// Lets each edition keep its own reader state and persisted bookmark.
class CatalogEditionReader extends StatefulWidget {
  const CatalogEditionReader({
    super.key,
    required this.initial,
    required this.alternate,
    required this.reader,
    this.onEditionChanged,
  });

  final CatalogFullWork initial, alternate;
  final ValueChanged<CatalogFullWork>? onEditionChanged;
  final Widget Function(CatalogFullWork, CatalogEditionControls) reader;

  @override
  State<CatalogEditionReader> createState() => _CatalogEditionReaderState();
}

class _CatalogEditionReaderState extends State<CatalogEditionReader> {
  late var _current = widget.initial;

  @override
  Widget build(BuildContext context) {
    final next = _current.bookmarkKey == widget.initial.bookmarkKey
        ? widget.alternate
        : widget.initial;
    final switchLabel = '${next.editionLabel}으로 전환';
    return KeyedSubtree(
      key: ValueKey(_current.bookmarkKey),
      child: widget.reader(
        _current,
        (enabled, beforeSwitch) => Tooltip(
          message: switchLabel,
          excludeFromSemantics: true,
          child: TextButton.icon(
            key: const ValueKey('full-work-edition'),
            onPressed: enabled
                ? () {
                    beforeSwitch();
                    setState(() => _current = next);
                    widget.onEditionChanged?.call(next);
                  }
                : null,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.swap_horiz, size: 17),
            style: TextButton.styleFrom(
              minimumSize: const Size.square(PaperLayout.minTarget),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            ),
            label: Text(
              _current.editionLabel,
              semanticsLabel: '${_current.editionLabel}, $switchLabel',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.2),
            ),
          ),
        ),
      ),
    );
  }
}

enum _PassageAction { collect, transcribe, placeOnDesk }

typedef _SelectedExcerpt = ({String text, PencilMark mark});

class _CatalogFullWorkPageState extends State<CatalogFullWorkPage> {
  static const _minSize = 14.0, _maxSize = 36.0;
  bool get _canUnderline => widget.allowUnderline || widget.onCollect != null;
  late var _edition = _loadEdition();
  var _chapter = 0, _offset = 0;
  var _fontSize = 18.0;
  bool _savingShelf = false;
  var _saving = false, _bookmarkReadFailed = false, _pinching = false;
  var _underlining = false, _nativeSelection = false;
  bool _toolsVisible = false;
  final _chapterPositions = <int, int>{};
  final _pageScroll = ScrollController(keepScrollOffset: false);
  ({int pointer, Offset position, Duration time})? _toolTap;
  TextRange? _selection;
  final _savedMarks = <FullWorkChapter, List<PencilMark>>{};
  String? _statusMessage;
  final _paragraphKey = GlobalKey();
  final _paragraphFocus = FocusNode();
  final _trace = ValueNotifier<TextRange?>(null);
  ({int pointer, TextRange anchor, Offset point})? _stroke;
  static final _sentences = RegExp(r'[^\s][^.!?。！？\n]*(?:[.!?。！？]+|(?=\n|$))');
  CatalogReadingLayout? _layout;
  Object? _layoutKey;
  final _touches = <int, Offset>{};
  var _touchOrigin = Offset.zero;
  var _touchStart = Duration.zero;
  var _canSwipe = false, _swipeStarted = false;
  var _pinchDistance = 0.0, _pinchFont = 18.0;
  var _bookmarkRequest = 0;

  Future<List<FullWorkChapter>> _loadEdition() async {
    final chapters = await widget.work.load();
    if (chapters.isEmpty || !mounted) return chapters;
    try {
      final saved = await widget.bookmarks.loadPosition(
        widget.work.bookmarkKey,
        widget.work.textRevisions,
      );
      if (!mounted) return chapters;
      if (saved != null) {
        _chapter = saved.chapter.clamp(0, chapters.length - 1);
        _offset = saved.offset.clamp(
          0,
          chapters[_chapter].paragraphs.join('\n\n').length,
        );
        _fontSize = saved.fontSize.clamp(_minSize, _maxSize);
      } else if (widget.openingPassage case final passage?) {
        _chapter = catalogOpeningChapter(widget.work, chapters, passage) ?? 0;
      }
      _bookmarkReadFailed = false;
      final key = widget.catalogKey ?? widget.shelf?.book.key;
      if (key != null) {
        unawaited(_remember());
        try {
          await widget.bookmarks.saveRecentWork(key, widget.work.bookmarkKey);
        } on Object {
          // The edition bookmark is still stored independently.
        }
      }
    } on Object {
      _bookmarkReadFailed = true;
    }
    return chapters;
  }

  void _notify(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      ),
    );
  }

  Future<void> _remember() async {
    if (_bookmarkReadFailed) {
      _notify('책갈피를 읽지 못했어요. 작품을 다시 열어 주세요.');
      return;
    }
    final request = ++_bookmarkRequest;
    try {
      final revisions = widget.work.textRevisions;
      await widget.bookmarks.save(
        revisions.positionKey(
          widget.work.bookmarkKey,
          revisions.currentVersion,
        ),
        (chapter: _chapter, offset: _offset, fontSize: _fontSize),
      );
    } on Object {
      if (request == _bookmarkRequest) {
        _notify(
          '책갈피를 저장하지 못했어요.',
          action: SnackBarAction(label: '다시 저장', onPressed: _remember),
        );
      }
    }
  }

  void _jump(int chapter, int offset) {
    if (_saving || (_chapter == chapter && _offset == offset)) return;
    ContextMenuController.removeAny();
    FocusScope.of(context).unfocus();
    _cancelStroke();
    _nativeSelection = false;
    if (_chapter != chapter) _chapterPositions[_chapter] = _offset;
    setState(() {
      _chapter = chapter;
      _offset = offset;
      _selection = null;
      _statusMessage = null;
      _underlining = false;
    });
    unawaited(_remember());
  }

  void _movePage(
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
    int step,
  ) {
    final next = layout.pageAt(_offset) + step;
    if (next >= 0 && next < layout.pages.length) {
      _jump(_chapter, layout.pages[next].start);
    } else if (step > 0 && _chapter + 1 < chapters.length) {
      _jump(_chapter + 1, 0);
    } else if (step < 0 && _chapter > 0) {
      final previous = chapters[_chapter - 1];
      _jump(_chapter - 1, previous.paragraphs.join('\n\n').length);
    }
  }

  void _moveChapter(List<FullWorkChapter> chapters, int step) {
    final next = _chapter + step;
    if (next >= 0 && next < chapters.length) {
      _jump(next, _chapterPositions[next] ?? 0);
    }
  }

  void _resize(double requested, {bool remember = true}) {
    final size = requested.clamp(_minSize, _maxSize).roundToDouble();
    if (_saving || size == _fontSize) return;
    ContextMenuController.removeAny();
    FocusScope.of(context).unfocus();
    _cancelStroke();
    _nativeSelection = false;
    setState(() {
      _fontSize = size;
      _selection = null;
      _statusMessage = null;
    });
    if (remember) unawaited(_remember());
  }

  void _toggleUnderline() {
    _cancelStroke();
    setState(() {
      _underlining = !_underlining;
      _selection = null;
      _statusMessage = null;
    });
    if (_underlining) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _underlining) _paragraphFocus.requestFocus();
      });
    } else {
      _paragraphFocus.unfocus();
    }
  }

  void _cancelStroke() {
    _stroke = null;
    _trace.value = null;
  }

  TextRange? _characterAt(PointerEvent event, String text) {
    final paragraph = _paragraphKey.currentContext?.findRenderObject();
    if (paragraph is! RenderParagraph || !paragraph.hasSize) return null;
    return passageCharacterAt(paragraph, text, event.position);
  }

  void _chooseSentence(
    String text, {
    bool backward = false,
    bool extend = false,
  }) {
    if (_saving) return;
    final matches = _sentences.allMatches(text);
    final selection = _selection;
    final candidates = backward
        ? matches
              .where((match) => match.start < (selection?.start ?? text.length))
              .toList()
              .reversed
        : matches.where((match) => match.end > (selection?.end ?? 0));
    final sentence = candidates.firstOrNull;
    if (sentence == null) return;
    setState(() {
      _statusMessage = null;
      _selection = TextRange(
        start: extend ? selection?.start ?? sentence.start : sentence.start,
        end: sentence.end,
      );
    });
  }

  void _toggleReadingTools() {
    if (_saving || _underlining || _pinching || _nativeSelection) return;
    setState(() => _toolsVisible = !_toolsVisible);
  }

  void _touchDown(PointerDownEvent event, String text) {
    if (_saving || event.buttons != kPrimaryButton) return;
    _toolTap =
        _toolTap == null &&
            _touches.isEmpty &&
            !_underlining &&
            !_nativeSelection &&
            event.position.dx >= 22
        ? (
            pointer: event.pointer,
            position: event.position,
            time: event.timeStamp,
          )
        : null;
    if (event.kind == PointerDeviceKind.touch) {
      if (_touches.isEmpty) {
        _touchOrigin = event.localPosition;
        _touchStart = event.timeStamp;
        _swipeStarted = false;
        // Leave the app-wide back gesture in control of the left edge.
        _canSwipe =
            event.position.dx >= 22 && !_underlining && !_nativeSelection;
      }
      _touches[event.pointer] = event.localPosition;
      if (_touches.length > 1) {
        _cancelStroke();
        _canSwipe = false;
        if (_touches.length == 2) {
          _pinching = true;
          _pinchFont = _fontSize;
          _pinchDistance =
              (_touches.values.first - _touches.values.last).distance;
        }
        return;
      }
    }
    if (!_underlining ||
        _pinching ||
        _stroke != null ||
        event.position.dx < 22) {
      return;
    }
    final anchor = _characterAt(event, text);
    if (anchor != null) {
      _stroke = (pointer: event.pointer, anchor: anchor, point: event.position);
    }
  }

  void _touchMove(PointerMoveEvent event, String text) {
    if (_toolTap case final tap?
        when tap.pointer == event.pointer &&
            (tap.position - event.position).distance >= 12) {
      _toolTap = null;
    }
    final touch = _touches.containsKey(event.pointer);
    if (touch) _touches[event.pointer] = event.localPosition;
    final stroke = _stroke;
    if (stroke != null && stroke.pointer == event.pointer) {
      if ((event.position - stroke.point).distance < 4 &&
          _trace.value == null) {
        return;
      }
      final range = _strokeRange(event, text, stroke.anchor);
      if (range != null) _trace.value = range;
      return;
    }
    if (!touch) return;
    if (_canSwipe &&
        !_swipeStarted &&
        (event.localPosition - _touchOrigin).distance >= 12) {
      _swipeStarted = true;
      if (event.timeStamp - _touchStart >= kLongPressTimeout) _canSwipe = false;
    }
    if (_pinching && _touches.length == 2 && _pinchDistance > 0) {
      final distance = (_touches.values.first - _touches.values.last).distance;
      _resize(_pinchFont * distance / _pinchDistance, remember: false);
    }
  }

  TextRange? _strokeRange(PointerEvent event, String text, TextRange anchor) {
    final tip = _characterAt(event, text);
    return tip == null
        ? null
        : TextRange(
            start: math.min(anchor.start, tip.start),
            end: math.max(anchor.end, tip.end),
          );
  }

  void _touchEnd(
    PointerEvent event,
    String text,
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
  ) {
    if (_toolTap case final tap? when tap.pointer == event.pointer) {
      _toolTap = null;
      if (event is PointerUpEvent &&
          event.timeStamp - tap.time < kLongPressTimeout &&
          (tap.position - event.position).distance < 12) {
        _toggleReadingTools();
      } else if (event is PointerUpEvent &&
          _canUnderline &&
          (tap.position - event.position).distance < 12) {
        final character = _characterAt(event, text);
        if (character != null) {
          final sentence = _sentences
              .allMatches(text)
              .where(
                (match) =>
                    match.start <= character.start &&
                    character.start < match.end,
              )
              .firstOrNull;
          if (sentence != null) {
            setState(() {
              _underlining = true;
              _selection = TextRange(start: sentence.start, end: sentence.end);
            });
          }
        }
      }
    }
    final stroke = _stroke;
    if (stroke != null && stroke.pointer == event.pointer) {
      final last =
          event is PointerUpEvent &&
              (event.position - stroke.point).distance >= 4
          ? _strokeRange(event, text, stroke.anchor)
          : null;
      final range = last ?? _trace.value;
      _cancelStroke();
      if (event is PointerUpEvent) {
        if (range != null) {
          setState(() {
            _selection = range;
            _statusMessage = null;
          });
        } else if (_selection case final selection?
            when stroke.anchor.start >= selection.start &&
                stroke.anchor.end <= selection.end) {
          setState(() {
            _selection = null;
            _statusMessage = null;
          });
        }
      }
    }
    if (_touches.remove(event.pointer) == null || _touches.isNotEmpty) return;
    if (_pinching) {
      _pinching = false;
      unawaited(_remember());
      return;
    }
    if (event is! PointerUpEvent || !_canSwipe || !_swipeStarted || _saving) {
      return;
    }
    final delta = event.localPosition - _touchOrigin;
    if (delta.dx.abs() >= 46 && delta.dx.abs() > delta.dy.abs() * 1.2) {
      _movePage(chapters, layout, delta.dx < 0 ? 1 : -1);
    } else if (delta.dy.abs() >= 46 &&
        delta.dy.abs() > delta.dx.abs() * 1.2 &&
        (!_pageScroll.hasClients ||
            _pageScroll.position.maxScrollExtent <= 1)) {
      _moveChapter(chapters, delta.dy < 0 ? 1 : -1);
    }
  }

  Future<void> _collect(
    FullWorkChapter chapter,
    _SelectedExcerpt excerpt, {
    _PassageAction action = _PassageAction.collect,
  }) async {
    final save = switch (action) {
      _PassageAction.collect => widget.onCollect,
      _PassageAction.transcribe => widget.onTranscribe,
      _PassageAction.placeOnDesk => widget.onPlaceOnDesk,
    };
    final savesOriginal =
        action == _PassageAction.collect &&
        (widget.collectLabel == '원문 담기' || widget.collectLabel == '원문만 담기');
    if (_saving || save == null || excerpt.text.isEmpty) return;
    _cancelStroke();
    setState(() => _saving = true);
    var saved = false;
    try {
      final source = widget.work;
      final license = source.license == null ? '' : ' · ${source.license}';
      final details = source.citation.split('\n').first;
      final section = chapter.title == widget.title
          ? ''
          : ' · ${chapter.title}';
      final credit = source.citation.startsWith('${widget.title} · ')
          ? '$details$section · 발췌'
          : '${widget.title} · ${widget.author}$section · 발췌'
                ' · $details · ${source.source}$license';
      final result = await save(excerpt.text, credit);
      if (result == null) return;
      saved = result;
    } on Object {
      saved = false;
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          if (saved) {
            if (savesOriginal) {
              _savedMarks[chapter] = PencilMark.normalize([
                ...?_savedMarks[chapter],
                excerpt.mark,
              ]);
            }
            _selection = null;
            _statusMessage = savesOriginal ? '원문을 담았어요.' : null;
            _underlining = false;
          }
        });
      }
    }
    if (!mounted) return;
    if (saved) {
      FocusScope.of(context).unfocus();
    } else {
      _notify(
        switch (action) {
          _PassageAction.collect => '원문을 담지 못했어요.',
          _PassageAction.transcribe => '필사를 열지 못했어요.',
          _PassageAction.placeOnDesk => '책상에 펼치지 못했어요.',
        },
        action: SnackBarAction(
          label: switch (action) {
            _PassageAction.collect => '다시 담기',
            _PassageAction.transcribe => '다시 열기',
            _PassageAction.placeOnDesk => '다시 펼치기',
          },
          onPressed: () => _collect(chapter, excerpt, action: action),
        ),
      );
    }
  }

  bool get _atCafe => widget.cafeCover != null;

  Future<void> _openSource(Uri url) async {
    if (_atCafe) {
      await copyCafeReadingLink(context, url);
      return;
    }
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // The platform may not have a handler for this link.
    }
    _notify('링크를 열지 못했어요. 다시 눌러 주세요.');
  }

  Future<void> _copy(String selected) async {
    final selection = _selection;
    var message = '구절을 복사했어요.';
    try {
      await Clipboard.setData(ClipboardData(text: selected));
    } on Object {
      message = '구절을 복사하지 못했어요.';
    }
    if (mounted && _selection == selection) {
      setState(() => _statusMessage = message);
    }
  }

  Widget _text(
    String text,
    TextStyle style,
    Key key,
    List<PencilMark> savedMarks,
  ) {
    if (!_canUnderline) {
      return SelectionArea(
        key: key,
        onSelectionChanged: (content) {
          if (!_canSwipe || !_swipeStarted || _touches.isEmpty) {
            _nativeSelection = content?.plainText.isNotEmpty ?? false;
          }
        },
        contextMenuBuilder: (context, region) => PaperSelectionMenu(
          anchors: region.contextMenuAnchors,
          editActions: region.contextMenuButtonItems
              .where((item) => item.type == ContextMenuButtonType.copy)
              .toList(),
          writingActions: const [],
          otherActions: const [],
        ),
        child: Text(text, style: style),
      );
    }
    final painter = PaperPassageUnderline(
      paragraphKey: _paragraphKey,
      selection: _selection,
      savedMarks: savedMarks,
      trace: _trace,
    );
    return CallbackShortcuts(
      bindings: _underlining
          ? {
              const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                  _chooseSentence(text),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                  _chooseSentence(text, backward: true),
              const SingleActivator(
                LogicalKeyboardKey.arrowDown,
                shift: true,
              ): () =>
                  _chooseSentence(text, extend: true),
              const SingleActivator(LogicalKeyboardKey.escape):
                  _toggleUnderline,
            }
          : const {},
      child: Focus(
        focusNode: _paragraphFocus,
        canRequestFocus: _underlining,
        child: Semantics(
          customSemanticsActions: _underlining
              ? {
                  const CustomSemanticsAction(label: '다음 문장 고르기'): () =>
                      _chooseSentence(text),
                  const CustomSemanticsAction(label: '이전 문장 고르기'): () =>
                      _chooseSentence(text, backward: true),
                  const CustomSemanticsAction(label: '다음 문장까지 고르기'): () =>
                      _chooseSentence(text, extend: true),
                  const CustomSemanticsAction(label: '긋기 끝내기'):
                      _toggleUnderline,
                }
              : null,
          child: CustomPaint(
            key: key,
            foregroundPainter: painter,
            child: Text(text, key: _paragraphKey, style: style),
          ),
        ),
      ),
    );
  }

  Widget _pageNumber(
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
    int index, {
    bool showChapter = false,
  }) {
    final chapter = chapters[_chapter].title;
    final total = layout.pages.length;
    return Center(
      child: Tooltip(
        message: '목차',
        excludeFromSemantics: true,
        child: TextButton(
          onPressed: _saving || _savingShelf
              ? null
              : () => unawaited(_showContents(chapters, layout)),
          style: TextButton.styleFrom(
            minimumSize: const Size.square(PaperLayout.minTarget),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showChapter && chapters.length > 1)
                ExcludeSemantics(
                  child: Text(
                    chapter,
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${index + 1} / $total쪽',
                  key: const ValueKey('full-work-page-number'),
                  semanticsLabel: '목차 열기. $chapter, ${index + 1}쪽, 모두 $total쪽',
                  style: const TextStyle(
                    decoration: TextDecoration.underline,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _readingFooter(
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
    int index,
    FullWorkChapter chapter,
    _SelectedExcerpt? selected,
    double controlsHeight,
  ) {
    final total = layout.pages.length;
    final collectable = widget.onCollect != null;
    final canPlace = widget.onPlaceOnDesk != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: SizedBox(
        height: controlsHeight,
        child: Row(
          children: [
            IconButton(
              tooltip: '이전 쪽',
              onPressed: _saving || (_chapter == 0 && index == 0)
                  ? null
                  : () => _movePage(chapters, layout, -1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: !_canUnderline
                  ? _pageNumber(chapters, layout, index)
                  : selected == null
                  ? Row(
                      children: [
                        Expanded(child: _pageNumber(chapters, layout, index)),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: _saving ? null : _toggleUnderline,
                            style: TextButton.styleFrom(
                              minimumSize: const Size.square(
                                PaperLayout.minTarget,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text(
                              '구절 긋기',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, height: 1.2),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.onTranscribe == null)
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => unawaited(_copy(selected.text)),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                            ),
                            child: const Text('복사', maxLines: 1),
                          ),
                        if (collectable && !canPlace)
                          Flexible(
                            child: TextButton(
                              onPressed: _saving
                                  ? null
                                  : () =>
                                        unawaited(_collect(chapter, selected)),
                              style: TextButton.styleFrom(
                                backgroundColor: widget.onTranscribe == null
                                    ? panelSelectedColor(paper)
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              child: Text(
                                widget.collectLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        if (canPlace)
                          Flexible(
                            flex: 2,
                            child: TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => unawaited(
                                      _collect(
                                        chapter,
                                        selected,
                                        action: _PassageAction.placeOnDesk,
                                      ),
                                    ),
                              style: TextButton.styleFrom(
                                backgroundColor: panelSelectedColor(paper),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                              ),
                              child: Text(
                                widget.placeOnDeskLabel,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        if (widget.onTranscribe != null) ...[
                          Flexible(
                            child: TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => unawaited(
                                      _collect(
                                        chapter,
                                        selected,
                                        action: _PassageAction.transcribe,
                                      ),
                                    ),
                              style: TextButton.styleFrom(
                                backgroundColor: canPlace
                                    ? null
                                    : panelSelectedColor(paper),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              child: const Text(
                                '필사하기',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          PopupMenuButton<void>(
                            tooltip: '구절 더 보기',
                            enabled: !_saving,
                            itemBuilder: (_) => [
                              if (canPlace && collectable)
                                PopupMenuItem(
                                  onTap: () =>
                                      unawaited(_collect(chapter, selected)),
                                  child: Text(widget.collectLabel),
                                ),
                              PopupMenuItem(
                                onTap: () => unawaited(_copy(selected.text)),
                                child: const Text('복사'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
            ),
            IconButton(
              tooltip: '다음 쪽',
              onPressed:
                  _saving ||
                      (_chapter == chapters.length - 1 && index == total - 1)
                  ? null
                  : () => _movePage(chapters, layout, 1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readingNotice(String message) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: const TextStyle(fontSize: 12, height: 1.2, color: muted),
      textAlign: TextAlign.center,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    ),
  );

  TextStyle _editionStyle(TextStyle style) => widget.work.language == '일본어'
      ? style.copyWith(
          locale: const Locale('ja'),
          fontFamilyFallback: japaneseReadingFallback,
        )
      : style;

  Future<void> _showContents(
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
  ) async {
    final currentChapter = _chapter;
    final currentOffset = _offset;
    final pageIndex = layout.pageAt(currentOffset);
    final pageCount = layout.pages.length;
    String pageInput = '';
    String? pageError;

    final destination = await Navigator.of(context)
        .push<({int chapter, int offset})>(
          paperPanelRoute(
            (context) => PaperPanel(
              header: PaperPanelHeader(
                '목차',
                subtitle: widget.title,
                backLabel: '작품 읽기로 돌아가기',
                allowWritingReturn: false,
              ),
              child: ListView.builder(
                key: const ValueKey('full-work-chapters'),
                padding: const EdgeInsets.symmetric(
                  horizontal: PaperLayout.pageGutter,
                ),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: chapters.length + 1,
                itemBuilder: (context, row) {
                  if (row == 0) {
                    return StatefulBuilder(
                      builder: (context, updateForm) {
                        void goToPage() {
                          final number = int.tryParse(pageInput);
                          if (number == null ||
                              number < 1 ||
                              number > pageCount) {
                            updateForm(() {
                              pageError = pageCount == 1
                                  ? '1쪽을 입력해 주세요.'
                                  : '1부터 $pageCount까지 입력해 주세요.';
                            });
                            return;
                          }
                          FocusScope.of(context).unfocus();
                          Navigator.of(context).pop((
                            chapter: currentChapter,
                            offset: layout.pages[number - 1].start,
                          ));
                        }

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('이 장에서 쪽 이동'),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      key: const ValueKey('catalog-page-jump'),
                                      initialValue: pageInput,
                                      keyboardType: TextInputType.number,
                                      textInputAction: TextInputAction.go,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: InputDecoration(
                                        labelText: '쪽 번호',
                                        hintText: pageCount == 1
                                            ? '1쪽'
                                            : '1–$pageCount쪽',
                                        errorText: pageError,
                                      ),
                                      onChanged: (text) {
                                        pageInput = text;
                                        if (pageError != null) {
                                          updateForm(() => pageError = null);
                                        }
                                      },
                                      onFieldSubmitted: (_) => goToPage(),
                                    ),
                                  ),
                                  const SizedBox(width: PaperLayout.actionGap),
                                  TextButton(
                                    onPressed: goToPage,
                                    child: const Text('이동'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }
                  final index = row - 1;
                  final isCurrent = index == currentChapter;
                  return ListTile(
                    selected: isCurrent,
                    title: Text(chapters[index].title),
                    subtitle: isCurrent
                        ? Text('읽는 중 · ${pageIndex + 1} / $pageCount쪽')
                        : null,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).pop((
                      chapter: index,
                      offset: isCurrent ? currentOffset : 0,
                    )),
                  );
                },
              ),
            ),
          ),
        );
    if (mounted && destination != null) {
      _jump(destination.chapter, destination.offset);
    }
  }

  Widget _fontSizeControls(ValueChanged<double> onResize) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox.square(
        dimension: PaperLayout.minTarget,
        child: IconButton(
          tooltip: '글자 작게',
          onPressed: _saving || _fontSize <= _minSize
              ? null
              : () => onResize(_fontSize - 2),
          icon: const Icon(Icons.remove),
        ),
      ),
      SizedBox(
        width: MediaQuery.textScalerOf(context).scale(24),
        child: Semantics(
          label: '글자 크기',
          value: '${_fontSize.round()}',
          excludeSemantics: true,
          child: Text(
            '${_fontSize.round()}',
            key: const ValueKey('full-work-font-size'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: brandInk, fontSize: 14),
          ),
        ),
      ),
      SizedBox.square(
        dimension: PaperLayout.minTarget,
        child: IconButton(
          tooltip: '글자 크게',
          onPressed: _saving || _fontSize >= _maxSize
              ? null
              : () => onResize(_fontSize + 2),
          icon: const Icon(Icons.add),
        ),
      ),
    ],
  );

  bool get _onShelf {
    final shelf = widget.shelf;
    return shelf != null &&
        shelf.owner.library.sourceBooks.any(
          (book) => book.key == shelf.book.key,
        );
  }

  Future<void> _changeShelf({
    required bool saved,
    BuildContext? toolsContext,
  }) async {
    final shelf = widget.shelf;
    if (shelf == null || _savingShelf || _saving || shelf.owner.saving) return;
    final request = shelf.book.copy(
      edition: widget.work.bookmarkKey.toString(),
    );
    setState(() => _savingShelf = true);
    final success = await shelf.owner.setShelfSourceBook(request, saved: saved);
    if (!mounted) return;
    setState(() => _savingShelf = false);
    if (success &&
        toolsContext != null &&
        toolsContext.mounted &&
        ModalRoute.isCurrentOf(toolsContext) == true) {
      Navigator.of(toolsContext).pop();
    }
    _notify(
      success
          ? (saved ? '책장에 꽂았어요.' : '책장에서 뺐어요.')
          : '책장에 저장하지 못했어요. 다시 눌러 주세요.',
    );
  }

  Widget _shelfControl() {
    final shelf = widget.shelf!;
    return ListenableBuilder(
      listenable: shelf.owner,
      builder: (_, _) => _onShelf
          ? ConstrainedBox(
              key: const ValueKey('catalog-shelf-pinned'),
              constraints: const BoxConstraints(
                minHeight: PaperLayout.minTarget,
              ),
              child: const Align(
                alignment: AlignmentDirectional.centerEnd,
                heightFactor: 1,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(Icons.bookmark, color: muted, size: 18),
                        ),
                        TextSpan(text: ' 책장에 꽂힘'),
                      ],
                    ),
                    style: TextStyle(color: muted, fontSize: 14),
                  ),
                ),
              ),
            )
          : TextButton.icon(
              key: const ValueKey('catalog-shelf-pin'),
              onPressed: _saving || _savingShelf || shelf.owner.saving
                  ? null
                  : () => unawaited(_changeShelf(saved: true)),
              icon: const Icon(Icons.bookmark_border, size: 18),
              label: const Text('책장에 꽂기'),
              style: TextButton.styleFrom(
                minimumSize: const Size.square(PaperLayout.minTarget),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
            ),
    );
  }

  Future<void> _showReadingTools() => Navigator.of(context).push<void>(
    paperPanelRoute(
      (context) => StatefulBuilder(
        builder: (context, setPanelState) {
          final edition = widget.editionControls?.call(
            !_saving,
            () => Navigator.of(context).pop(),
          );
          final citation = SelectionArea(child: Text(widget.work.citation));
          return PaperPanel(
            header: PaperPanelHeader(
              '읽기 도구',
              backLabel: widget.title,
              allowWritingReturn: false,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                PaperLayout.pageGutter,
                16,
                PaperLayout.pageGutter,
                24,
              ),
              children: [
                if (_onShelf) ...[
                  ListTile(
                    leading: const Icon(Icons.bookmark_remove_outlined),
                    title: const Text('책장에서 빼기'),
                    onTap: () => unawaited(
                      _changeShelf(saved: false, toolsContext: context),
                    ),
                  ),
                  const Divider(),
                ],
                const Text('글자 크기'),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _fontSizeControls((size) {
                    _resize(size);
                    setPanelState(() {});
                  }),
                ),
                const Divider(),
                const Text('판본과 출처'),
                if (edition != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: edition,
                  ),
                if (!_atCafe) citation,
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => _openSource(widget.work.source),
                      child: Text(_atCafe ? '출처 링크 복사' : '출처 열기'),
                    ),
                    for (final (label, source) in widget.work.otherVolumes)
                      TextButton(
                        onPressed: () => _openSource(source),
                        child: Text(_atCafe ? '$label 링크 복사' : label),
                      ),
                    if (widget.work.license case final license?)
                      TextButton(
                        onPressed: () => _openSource(license),
                        child: Text(_atCafe ? '라이선스 링크 복사' : '라이선스 보기'),
                      ),
                  ],
                ),
                if (_atCafe) citation,
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _readingHeader({String? chapterTitle}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      PaperHeaderRow(
        compactActions: true,
        children: [
          PaperBackButton(
            label: widget.backLabel,
            enabled: !_saving && !_savingShelf,
          ),
          Expanded(
            child: PaperPanelTitle(
              widget.title,
              fontSize: PaperLayout.screenTitleSize,
            ),
          ),
          IconButton(
            tooltip: '읽기 도구',
            onPressed: _saving || _savingShelf ? null : _showReadingTools,
            icon: const Icon(Icons.more_horiz),
          ),
        ],
      ),
      if (chapterTitle != null)
        PaperActionBar(
          primary: widget.shelf == null ? null : _shelfControl(),
          children: [
            Text(
              chapterTitle,
              key: const ValueKey('full-work-chapter'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: muted),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
    ],
  );

  Widget _reader(List<FullWorkChapter> chapters) {
    final chapter = chapters[_chapter];
    final theme = Theme.of(context).textTheme;
    final style = _editionStyle(
      DefaultTextStyle.of(context).style
          .merge(theme.bodyLarge)
          .copyWith(color: ink, fontSize: _fontSize, height: 1.75),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final gutter = (box.maxWidth * .055).clamp(14.0, 24.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: _readingPaper(chapters, style),
            ),
            if (_toolsVisible && !_underlining)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: PaperMenuSurface(
                  color: widget.cafeCover == null
                      ? paper
                      : const Color(0xfff7f1e6),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: _readingHeader(
                      chapterTitle: chapter.title == widget.title
                          ? widget.author
                          : chapter.title,
                    ),
                  ),
                ),
              ),
            if (_underlining)
              Positioned(
                top: 0,
                right: 0,
                child: PaperMenuSurface(
                  color: paper,
                  child: IconButton(
                    tooltip: '긋기 끝내기',
                    onPressed: _saving ? null : _toggleUnderline,
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _readingPaper(List<FullWorkChapter> chapters, TextStyle style) {
    final chapter = chapters[_chapter];
    return LayoutBuilder(
      builder: (context, box) {
        const pagePadding = EdgeInsets.only(top: 8, bottom: 4);
        final scaler = MediaQuery.textScalerOf(context);
        final controlsHeight = math.max(
          PaperLayout.minTarget,
          math.max(scaler.scale(12) * 3.6, scaler.scale(14) * 2.4 + 8),
        );
        final footerHeight = controlsHeight + 4;
        // Reserve the same paper margins with the controls open or closed.
        final height = math.max(
          1.0,
          box.maxHeight - pagePadding.vertical - footerHeight,
        );
        final direction = Directionality.of(context);
        final layoutKey = (
          chapter,
          box.maxWidth,
          height,
          style,
          scaler,
          direction,
        );
        if (_layoutKey != layoutKey) {
          _cancelStroke();
          _selection = null;
          _statusMessage = null;
          _layout = CatalogReadingLayout(
            chapter,
            width: box.maxWidth,
            height: height,
            style: style,
            scaler: scaler,
            direction: direction,
          );
          _layoutKey = layoutKey;
        }
        final layout = _layout!;
        final centerPoem =
            widget.work.isPoem &&
            chapters.length == 1 &&
            layout.pages.length == 1;
        final index = layout.pageAt(_offset);
        final page = layout.pages[index];
        final bounds = layout.pageTextRange(page);
        final text = layout.text.substring(bounds.start, bounds.end);
        final range = _selection;
        final selected = range != null && range.end <= text.length
            ? (
                text: text.substring(range.start, range.end).trim(),
                mark: PencilMark(
                  bounds.start + range.start,
                  bounds.start + range.end,
                ),
              )
            : null;
        final savedMarks = [
          for (final mark in _savedMarks[chapter] ?? const <PencilMark>[])
            if (mark.start < bounds.end && mark.end > bounds.start)
              PencilMark(
                math.max(mark.start, bounds.start) - bounds.start,
                math.min(mark.end, bounds.end) - bounds.start,
              ),
        ];
        final showFooter = (_toolsVisible && !_underlining) || selected != null;
        final controlsPaper = widget.cafeCover == null
            ? paper
            : const Color(0xfff7f1e6);
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              bottom: footerHeight,
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.enter):
                      _toggleReadingTools,
                },
                child: Focus(
                  child: Semantics(
                    container: true,
                    customSemanticsActions: {
                      CustomSemanticsAction(
                        label: _toolsVisible ? '읽기 도구 숨기기' : '읽기 도구 보기',
                      ): _toggleReadingTools,
                    },
                    child: Listener(
                      key: const ValueKey('full-work-page'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) => _touchDown(event, text),
                      onPointerMove: (event) => _touchMove(event, text),
                      onPointerUp: (event) =>
                          _touchEnd(event, text, chapters, layout),
                      onPointerCancel: (event) =>
                          _touchEnd(event, text, chapters, layout),
                      child: SingleChildScrollView(
                        key: ValueKey((_chapter, page.start, page.end)),
                        controller: _pageScroll,
                        padding: pagePadding,
                        physics: _underlining
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: centerPoem ? height : 0,
                          ),
                          child: Column(
                            mainAxisAlignment: centerPoem
                                ? MainAxisAlignment.center
                                : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _text(
                                text,
                                style,
                                ValueKey((
                                  'full-work-text',
                                  _chapter,
                                  page.start,
                                  page.end,
                                )),
                                savedMarks,
                              ),
                              if (page.illustration
                                  case final illustration?) ...[
                                const SizedBox(
                                  height: CatalogReadingLayout.artGap,
                                ),
                                Center(
                                  child: WorkIllustration(
                                    illustration,
                                    width: box.maxWidth,
                                    height: layout.artHeight,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!_toolsVisible && !_underlining)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: controlsHeight,
                  child: Center(
                    child: _pageNumber(
                      chapters,
                      layout,
                      index,
                      showChapter: false,
                    ),
                  ),
                ),
              ),
            if (!showFooter)
              if (_statusMessage case final message?)
                Positioned(
                  bottom: footerHeight,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: ColoredBox(
                        color: controlsPaper,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: _readingNotice(message),
                        ),
                      ),
                    ),
                  ),
                ),
            if (showFooter)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_statusMessage case final message?)
                      IgnorePointer(
                        child: Center(
                          child: ColoredBox(
                            color: controlsPaper,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              child: _readingNotice(message),
                            ),
                          ),
                        ),
                      ),
                    PaperMenuSurface(
                      color: controlsPaper,
                      child: _readingFooter(
                        chapters,
                        layout,
                        index,
                        chapter,
                        selected,
                        controlsHeight,
                      ),
                    ),
                  ],
                ),
              ),
            if (_saving)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(),
              ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _pageScroll.dispose();
    _paragraphFocus.dispose();
    _trace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PaperNavigationScope.maybeOf(context)?.name(context, widget.title);
    final reader = FutureBuilder<List<FullWorkChapter>>(
      future: _edition,
      builder: (context, snapshot) {
        final chapters = snapshot.data;
        final loading = snapshot.connectionState != ConnectionState.done;
        if (!loading && chapters != null && chapters.isNotEmpty) {
          return _reader(chapters);
        }
        return Column(
          children: [
            _readingHeader(),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('작품 전체를 불러오지 못했어요.'),
                          TextButton(
                            onPressed: () =>
                                setState(() => _edition = _loadEdition()),
                            child: const Text('다시 불러오기'),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
    final cover = widget.cafeCover;
    return PopScope(
      canPop: !_saving && !_savingShelf,
      child: cover == null
          ? PaperPanel(child: reader)
          : CafeReadingTable(
              deskCoverIndex: cover,
              header: const SizedBox.shrink(),
              child: reader,
            ),
    );
  }
}
