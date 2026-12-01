import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../source/catalog_bookmark.dart';
import '../source/catalog_full_work.dart';
import 'catalog_reading_layout.dart';
import 'paper.dart';
import 'paper_panel.dart';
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
    this.collectLabel = '원문만 담기',
  });

  final String title, author, collectLabel;
  final CatalogFullWork work;
  final CatalogBookmarkStore bookmarks;
  final Future<bool?> Function(String text, String citation)? onCollect;

  @override
  State<CatalogFullWorkPage> createState() => _CatalogFullWorkPageState();
}

class _CatalogFullWorkPageState extends State<CatalogFullWorkPage> {
  static const _minSize = 14.0, _maxSize = 36.0;
  late var _edition = _loadEdition();
  var _chapter = 0, _offset = 0;
  var _fontSize = 18.0;
  var _saving = false, _bookmarkReadFailed = false, _pinching = false;
  String? _selected;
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
      final saved = await widget.bookmarks.load(widget.work.source);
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
    messenger?.showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _remember() async {
    if (_bookmarkReadFailed) {
      _notify('책갈피를 읽지 못했어요. 작품을 다시 열어 주세요.');
      return;
    }
    final request = ++_bookmarkRequest;
    try {
      await widget.bookmarks.save(widget.work.source, (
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
    setState(() {
      _chapter = chapter;
      _offset = offset;
      _selected = null;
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
    setState(() {
      _fontSize = size;
      _selected = null;
    });
    if (remember) unawaited(_remember());
  }

  void _touchDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch || _saving) return;
    if (_touches.isEmpty) {
      _touchOrigin = event.localPosition;
      _touchStart = event.timeStamp;
      _swipeStarted = false;
      // Leave the app-wide back gesture in control of the left edge.
      _canSwipe = event.localPosition.dx >= 22 && _selected == null;
    }
    _touches[event.pointer] = event.localPosition;
    if (_touches.length == 2) {
      _canSwipe = false;
      _pinching = true;
      _pinchFont = _fontSize;
      _pinchDistance = (_touches.values.first - _touches.values.last).distance;
    }
  }

  void _touchMove(PointerMoveEvent event) {
    if (!_touches.containsKey(event.pointer)) return;
    _touches[event.pointer] = event.localPosition;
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

  void _touchEnd(
    PointerEvent event,
    List<FullWorkChapter> chapters,
    CatalogReadingLayout layout,
  ) {
    if (_touches.remove(event.pointer) == null || _touches.isNotEmpty) return;
    if (_pinching) {
      _pinching = false;
      unawaited(_remember());
      return;
    }
    if (event is! PointerUpEvent ||
        !_canSwipe ||
        _selected != null ||
        _saving) {
      return;
    }
    final delta = event.localPosition - _touchOrigin;
    if (delta.dx.abs() >= 46 && delta.dx.abs() > delta.dy.abs() * 1.2) {
      _movePage(chapters, layout, delta.dx < 0 ? 1 : -1);
    } else if (delta.dy.abs() >= 46 && delta.dy.abs() > delta.dx.abs() * 1.2) {
      _moveChapter(chapters, delta.dy < 0 ? 1 : -1);
    }
  }

  Future<void> _collect(FullWorkChapter chapter, String text) async {
    final save = widget.onCollect;
    if (_saving || save == null || text.trim().isEmpty) return;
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
          if (saved) _selected = null;
        });
      }
    }
    if (!mounted) return;
    if (saved) {
      FocusScope.of(context).unfocus();
      if (widget.collectLabel == '원문만 담기') _notify('원문을 담았어요.');
    } else {
      _notify(
        '원문을 담지 못했어요.',
        action: SnackBarAction(
          label: '다시 담기',
          onPressed: () => _collect(chapter, text),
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

  Widget _text(
    String text,
    TextStyle style,
    FullWorkChapter chapter,
    Key key,
  ) => SelectableText(
    text,
    key: key,
    style: style,
    onSelectionChanged: (selection, _) {
      final selected = selection.isValid && !selection.isCollapsed
          ? selection.textInside(text)
          : null;
      if (_selected != selected && mounted) {
        setState(() => _selected = selected);
      }
    },
    contextMenuBuilder: (context, editable) {
      final copy = editable.contextMenuButtonItems
          .where((item) => item.type == ContextMenuButtonType.copy)
          .toList();
      final selection = editable.textEditingValue.selection;
      return PaperSelectionMenu(
        anchors: editable.contextMenuAnchors,
        editActions: copy,
        writingActions: [
          if (widget.onCollect != null &&
              selection.isValid &&
              !selection.isCollapsed)
            ContextMenuButtonItem(
              label: widget.collectLabel,
              onPressed: _saving
                  ? null
                  : () {
                      ContextMenuController.removeAny();
                      unawaited(_collect(chapter, selection.textInside(text)));
                    },
            ),
        ],
        otherActions: const [],
      );
    },
  );

  Widget _controls(List<FullWorkChapter> chapters) => LayoutBuilder(
    builder: (context, box) => PaperActionBar(
      children: [
        SizedBox(
          width:
              (box.maxWidth -
                      2 * PaperLayout.minTarget -
                      2 * PaperLayout.actionGap)
                  .clamp(0, box.maxWidth),
          child: chapters.length == 1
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
                          child: Text(
                            chapter.title,
                            overflow: TextOverflow.ellipsis,
                          ),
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
                ),
        ),
        IconButton(
          tooltip: '글자 작게',
          onPressed: _saving || _fontSize <= _minSize
              ? null
              : () => _resize(_fontSize - 2),
          icon: const Icon(Icons.text_decrease),
        ),
        IconButton(
          tooltip: '글자 크게',
          onPressed: _saving || _fontSize >= _maxSize
              ? null
              : () => _resize(_fontSize + 2),
          icon: const Icon(Icons.text_increase),
        ),
      ],
    ),
  );

  Widget _source() => ExpansionTile(
    title: const Text('판본과 출처'),
    tilePadding: EdgeInsets.zero,
    children: [
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 120),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(widget.work.citation),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => _openSource(widget.work.source),
                    child: const Text('출처 열기'),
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
      ),
    ],
  );

  Widget _reader(List<FullWorkChapter> chapters) {
    final chapter = chapters[_chapter];
    final theme = Theme.of(context).textTheme;
    final style = DefaultTextStyle.of(context).style
        .merge(theme.bodyLarge)
        .copyWith(color: ink, fontSize: _fontSize, height: 1.75);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PaperLayout.pageGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _controls(chapters),
          _source(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                const pagePadding = EdgeInsets.symmetric(vertical: 12);
                const footer = PaperLayout.minTarget + 22;
                final height = (box.maxHeight - footer - pagePadding.vertical)
                    .clamp(1.0, double.infinity);
                final scaler = MediaQuery.textScalerOf(context);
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
                final total = layout.pages.length;
                final page = layout.pages[index];
                final selected = _selected;
                return Column(
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Listener(
                            key: const ValueKey('full-work-page'),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: _touchDown,
                            onPointerMove: _touchMove,
                            onPointerUp: (event) =>
                                _touchEnd(event, chapters, layout),
                            onPointerCancel: (event) =>
                                _touchEnd(event, chapters, layout),
                            child: SingleChildScrollView(
                              key: ValueKey((_chapter, page.start, page.end)),
                              padding: pagePadding,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _text(
                                    layout.pageText(page),
                                    style,
                                    chapter,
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
                    PaperActionFooter(
                      child: SizedBox(
                        height: PaperLayout.minTarget,
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: '이전 쪽',
                              onPressed:
                                  _saving || (_chapter == 0 && index == 0)
                                  ? null
                                  : () => _movePage(chapters, layout, -1),
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Expanded(
                              child:
                                  selected != null && widget.onCollect != null
                                  ? Center(
                                      child: TextButton(
                                        onPressed: _saving
                                            ? null
                                            : () {
                                                ContextMenuController.removeAny();
                                                unawaited(
                                                  _collect(chapter, selected),
                                                );
                                              },
                                        child: Text(
                                          widget.collectLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                  : Semantics(
                                      label: '책갈피 · ${index + 1}쪽, 모두 $total쪽',
                                      excludeSemantics: true,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.bookmark_outline,
                                            size: 15,
                                            color: muted,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              '${index + 1} / $total',
                                              key: const ValueKey(
                                                'full-work-page-number',
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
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
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: PaperPanel(
      header: PaperPanelHeader(
        widget.title,
        backLabel: '읽던 대목으로 돌아가기',
        allowWritingReturn: false,
        canClose: !_saving,
      ),
      child: FutureBuilder<List<FullWorkChapter>>(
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
      ),
    ),
  );
}
