import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../source/catalog_bookmark.dart';
import '../source/catalog_full_work.dart';
import 'cafe_reading.dart';
import 'catalog_reading_layout.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'paper_passage_underline.dart';
import 'paper_selection_menu.dart';
import 'work_illustration.dart';

class CatalogFullWorkPage extends StatefulWidget {
  const CatalogFullWorkPage({
    super.key,
    required this.title,
    required this.author,
    required this.work,
    this.bookmarks = const CatalogBookmarkStore(),
    this.onCollect,
    this.onOpenAtDesk,
    this.allowUnderline = false,
    this.collectLabel = '원문만 담기',
    this.backLabel = '읽던 대목으로 돌아가기',
    this.cafeCover,
    this.showCafeRoom = false,
    this.editionControls,
  });

  final String title, author, collectLabel, backLabel;
  final int? cafeCover;
  final bool allowUnderline;
  final bool showCafeRoom;
  final CatalogFullWork work;
  final Widget Function(bool enabled)? editionControls;
  final CatalogBookmarkStore bookmarks;
  final Future<bool?> Function(String text, String citation)? onCollect,
      onOpenAtDesk;

  @override
  State<CatalogFullWorkPage> createState() => _CatalogFullWorkPageState();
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
  final Widget Function(CatalogFullWork, Widget Function(bool)) reader;

  @override
  State<CatalogEditionReader> createState() => _CatalogEditionReaderState();
}

class _CatalogEditionReaderState extends State<CatalogEditionReader> {
  late var _current = widget.initial;

  @override
  Widget build(BuildContext context) {
    final options = [widget.initial, widget.alternate]
      ..sort((a, b) => (a.language ?? '').compareTo(b.language ?? ''));
    return KeyedSubtree(
      key: ValueKey(_current.bookmarkKey),
      child: widget.reader(
        _current,
        (enabled) => PaperActionBar(
          alignment: WrapAlignment.center,
          children: [
            for (final work in options)
              ChoiceChip(
                label: Text(work.editionLabel),
                showCheckmark: false,
                selected: _current.bookmarkKey == work.bookmarkKey,
                onSelected: enabled
                    ? (selected) {
                        if (!selected || identical(_current, work)) return;
                        setState(() => _current = work);
                        widget.onEditionChanged?.call(work);
                      }
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _CatalogFullWorkPageState extends State<CatalogFullWorkPage> {
  static const _minSize = 14.0, _maxSize = 36.0;
  bool get _canUnderline => widget.allowUnderline || widget.onCollect != null;
  late var _edition = _loadEdition();
  var _chapter = 0, _offset = 0;
  var _fontSize = 18.0;
  var _saving = false, _bookmarkReadFailed = false, _pinching = false;
  var _underlining = false, _nativeSelection = false;
  bool _sourceOpen = false;
  TextRange? _selection;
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
      final saved = await widget.bookmarks.load(widget.work.bookmarkKey);
      if (mounted && saved != null) {
        _chapter = saved.chapter.clamp(0, chapters.length - 1);
        _offset = saved.offset.clamp(
          0,
          chapters[_chapter].paragraphs.join('\n\n').length,
        );
        _fontSize = saved.fontSize.clamp(_minSize, _maxSize);
      }
      _bookmarkReadFailed = false;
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
      await widget.bookmarks.save(widget.work.bookmarkKey, (
        chapter: _chapter,
        offset: _offset,
        fontSize: _fontSize,
      ));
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
    if (next >= 0 && next < chapters.length) _jump(next, 0);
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

  void _touchDown(PointerDownEvent event, String text) {
    if (_saving || event.buttons != kPrimaryButton) return;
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
    } else if (delta.dy.abs() >= 46 && delta.dy.abs() > delta.dx.abs() * 1.2) {
      _moveChapter(chapters, delta.dy < 0 ? 1 : -1);
    }
  }

  Future<void> _collect(
    FullWorkChapter chapter,
    String text, {
    bool openAtDesk = false,
  }) async {
    final save = openAtDesk ? widget.onOpenAtDesk : widget.onCollect;
    final savesOriginal =
        !openAtDesk &&
        (widget.collectLabel == '원문 담기' || widget.collectLabel == '원문만 담기');
    if (_saving || save == null || text.trim().isEmpty) return;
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
      final result = await save(text.trim(), credit);
      if (result == null) return;
      saved = result;
    } on Object {
      saved = false;
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          if (saved) {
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
        '원문을 담지 못했어요.',
        action: SnackBarAction(
          label: '다시 담기',
          onPressed: () => _collect(chapter, text, openAtDesk: openAtDesk),
        ),
      );
    }
  }

  Future<void> _openSource(Uri url) async {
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

  Widget _text(String text, TextStyle style, Key key) {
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

  Widget _pageNumber(int index, int total) => Semantics(
    label: '책갈피 · ${index + 1}쪽, 모두 $total쪽',
    excludeSemantics: true,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.bookmark_outline, size: 15, color: muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '${index + 1} / $total',
            key: const ValueKey('full-work-page-number'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );

  Widget _readingFooter(
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
    int index,
    FullWorkChapter chapter,
    String? selected,
    double statusHeight,
  ) {
    final total = layout.pages.length;
    final collectable = widget.onCollect != null;
    return PaperActionFooter(
      child: Column(
        children: [
          if (_canUnderline)
            SizedBox(
              height: statusHeight,
              child: Center(
                child: _underlining || _statusMessage != null
                    ? Semantics(
                        liveRegion: true,
                        child: Text(
                          _statusMessage ??
                              (selected == null
                                  ? '문장 아래를 그어 보세요.'
                                  : '다시 그어 바꾸거나 밑줄을 눌러 지워요.'),
                          style: const TextStyle(fontSize: 12, color: muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : _pageNumber(index, total),
              ),
            ),
          SizedBox(
            height: PaperLayout.minTarget,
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
                      ? _pageNumber(index, total)
                      : selected == null
                      ? Center(
                          child: TextButton.icon(
                            onPressed: _saving ? null : _toggleUnderline,
                            icon: Icon(
                              _underlining ? Icons.close : Icons.edit_outlined,
                            ),
                            label: Text(
                              _underlining ? '긋기 끝내기' : '구절 긋기',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.onOpenAtDesk == null)
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => unawaited(_copy(selected)),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                ),
                                child: const Text('복사', maxLines: 1),
                              ),
                            if (collectable)
                              Flexible(
                                child: TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => unawaited(
                                          _collect(chapter, selected),
                                        ),
                                  style: TextButton.styleFrom(
                                    backgroundColor: panelSelectedColor(paper),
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
                            if (widget.onOpenAtDesk != null)
                              PopupMenuButton<bool>(
                                tooltip: '구절 더 보기',
                                enabled: !_saving,
                                onSelected: (desk) => unawaited(
                                  desk
                                      ? _collect(
                                          chapter,
                                          selected,
                                          openAtDesk: true,
                                        )
                                      : _copy(selected),
                                ),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: false,
                                    child: Text('복사'),
                                  ),
                                  PopupMenuItem(
                                    value: true,
                                    child: Text('책상에 펼치기'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                ),
                IconButton(
                  tooltip: '다음 쪽',
                  onPressed:
                      _saving ||
                          (_chapter == chapters.length - 1 &&
                              index == total - 1)
                      ? null
                      : () => _movePage(chapters, layout, 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chapterControl(List<FullWorkChapter> chapters) => chapters.length == 1
      ? Text(
          widget.author,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: muted),
        )
      : Semantics(
          label: '목차',
          child: DropdownButton<int>(
            key: const ValueKey('full-work-chapters'),
            value: _chapter,
            isExpanded: true,
            menuMaxHeight: 320,
            items: [
              for (final (index, chapter) in chapters.indexed)
                DropdownMenuItem(
                  value: index,
                  child: Text(chapter.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _saving
                ? null
                : (chapter) {
                    if (chapter != null && chapter != _chapter) {
                      _jump(chapter, 0);
                    }
                  },
          ),
        );

  Widget _fontSizeControls() => Row(
    children: [
      SizedBox.square(
        dimension: PaperLayout.minTarget,
        child: IconButton(
          tooltip: '글자 작게',
          onPressed: _saving || _fontSize <= _minSize
              ? null
              : () => _resize(_fontSize - 2),
          icon: const Icon(Icons.remove),
        ),
      ),
      Expanded(
        child: Semantics(
          label: '글자 크기',
          value: '${_fontSize.round()}',
          excludeSemantics: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '글자 크기',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 12),
              ),
              Text(
                '${_fontSize.round()}',
                key: const ValueKey('full-work-font-size'),
                style: const TextStyle(color: brandInk, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
      SizedBox.square(
        dimension: PaperLayout.minTarget,
        child: IconButton(
          tooltip: '글자 크게',
          onPressed: _saving || _fontSize >= _maxSize
              ? null
              : () => _resize(_fontSize + 2),
          icon: const Icon(Icons.add),
        ),
      ),
    ],
  );

  Widget _controls(List<FullWorkChapter> chapters) => LayoutBuilder(
    builder: (context, box) {
      final sizeWidth = math.min(
        box.maxWidth - PaperLayout.minTarget,
        2 * PaperLayout.minTarget + MediaQuery.textScalerOf(context).scale(56),
      );
      final chapterWidth = box.maxWidth - sizeWidth - PaperLayout.minTarget;
      final shareRow = chapterWidth >= (chapters.length == 1 ? 48 : 96);
      final controls = Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (shareRow) Expanded(child: _chapterControl(chapters)),
          SizedBox(width: sizeWidth, child: _fontSizeControls()),
          SizedBox.square(
            dimension: PaperLayout.minTarget,
            child: IconButton(
              tooltip: '판본과 출처',
              isSelected: _sourceOpen,
              onPressed: _saving
                  ? null
                  : () => setState(() => _sourceOpen = !_sourceOpen),
              icon: const Icon(Icons.info_outline),
              selectedIcon: const Icon(Icons.info),
            ),
          ),
        ],
      );
      return shareRow
          ? controls
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_chapterControl(chapters), controls],
            );
    },
  );

  Widget _source() => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 120),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectionArea(child: Text(widget.work.citation)),
          Wrap(
            children: [
              TextButton(
                onPressed: () => _openSource(widget.work.source),
                child: const Text('출처 열기'),
              ),
              for (final (label, source) in widget.work.otherVolumes)
                TextButton(
                  onPressed: () => _openSource(source),
                  child: Text(label),
                ),
              if (widget.work.license case final license?)
                TextButton(
                  onPressed: () => _openSource(license),
                  child: const Text('라이선스 보기'),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _reader(List<FullWorkChapter> chapters) {
    final chapter = chapters[_chapter];
    final theme = Theme.of(context).textTheme;
    final style = DefaultTextStyle.of(context).style
        .merge(theme.bodyLarge)
        .copyWith(color: ink, fontSize: _fontSize, height: 1.75);
    return Padding(
      padding: widget.cafeCover == null
          ? const EdgeInsets.symmetric(horizontal: PaperLayout.pageGutter)
          : const EdgeInsets.fromLTRB(18, 6, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _controls(chapters),
          if (_sourceOpen) _source(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                const pagePadding = EdgeInsets.symmetric(vertical: 8);
                final scaler = MediaQuery.textScalerOf(context);
                final statusHeight = _canUnderline
                    ? math.max(22.0, scaler.scale(12) * 1.35 + 1)
                    : 0.0;
                final footer = PaperLayout.minTarget + 22 + statusHeight;
                final height = (box.maxHeight - footer - pagePadding.vertical)
                    .clamp(1.0, double.infinity);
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
                final index = layout.pageAt(_offset);
                final page = layout.pages[index];
                final text = layout.pageText(page);
                final range = _selection;
                final selected = range != null && range.end <= text.length
                    ? text.substring(range.start, range.end).trim()
                    : null;
                return Column(
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Listener(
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
                              padding: pagePadding,
                              physics: _underlining
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              child: Column(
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
                          if (_saving)
                            const Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: LinearProgressIndicator(),
                            ),
                        ],
                      ),
                    ),
                    _readingFooter(
                      chapters,
                      layout,
                      index,
                      chapter,
                      selected,
                      statusHeight,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _paragraphFocus.dispose();
    _trace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleHeader = PaperPanelHeader(
      widget.title,
      backLabel: widget.backLabel,
      allowWritingReturn: false,
      canClose: !_saving,
    );
    final header = widget.editionControls == null
        ? titleHeader
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [titleHeader, widget.editionControls!(!_saving)],
          );
    final reader = FutureBuilder<List<FullWorkChapter>>(
      future: _edition,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final chapters = snapshot.data;
        if (chapters == null || chapters.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('작품 전체를 불러오지 못했어요.'),
                TextButton(
                  onPressed: () => setState(() => _edition = _loadEdition()),
                  child: const Text('다시 불러오기'),
                ),
              ],
            ),
          );
        }
        return _reader(chapters);
      },
    );
    final cover = widget.cafeCover;
    return PopScope(
      canPop: !_saving,
      child: cover == null
          ? PaperPanel(header: header, child: reader)
          : CafeReadingTable(
              showRoom: widget.showCafeRoom,
              compactReader: true,
              deskCoverIndex: cover,
              header: header,
              child: reader,
            ),
    );
  }
}
