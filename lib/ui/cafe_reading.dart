import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../cafe/cafe_home.dart';
import '../data/model.dart';
import '../data/writing_title.dart';
import '../source/catalog_bookmark.dart';
import '../source/original_scene.dart';
import '../source/original_readings.dart';
import 'cafe_desk.dart';
import 'paper.dart';
import 'original_credit.dart';
import 'paper_panel.dart';
import 'transcription_scene_note.dart';
import 'work_illustration.dart';

PageRoute<T> cafeReadingRoute<T>(
  WidgetBuilder builder, {
  required bool showRoom,
  bool approachingBook = false,
}) => PageRouteBuilder<T>(
  opaque: !showRoom,
  transitionDuration: Duration(milliseconds: approachingBook ? 320 : 190),
  reverseTransitionDuration: Duration(
    milliseconds: approachingBook ? 230 : 150,
  ),
  pageBuilder: (context, _, _) => Scaffold(
    backgroundColor: showRoom ? Colors.transparent : const Color(0xff553c2c),
    body: builder(context),
  ),
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: eased,
      child: approachingBook
          ? ScaleTransition(
              alignment: const Alignment(0, .58),
              scale: Tween(begin: .84, end: 1.0).animate(eased),
              child: child,
            )
          : child,
    );
  },
);

Future<void> copyCafeReadingLink(BuildContext context, Uri url) async {
  String message;
  try {
    await Clipboard.setData(ClipboardData(text: url.toString()));
    message = '링크를 복사했어요.';
  } on Object {
    message = '링크를 복사하지 못했어요. 다시 눌러 주세요.';
  }
  if (context.mounted) _showReadingMessage(context, message);
}

void _showReadingMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
    ),
  );
}

/// Reading uses the whole paper surface. Browsing keeps its café backdrop.
class CafeReadingTable extends StatelessWidget {
  const CafeReadingTable({
    super.key,
    this.showRoom = false,
    required this.header,
    required this.child,
    this.shelf = false,
    this.deskCoverIndex,
  });

  final bool showRoom, shelf;
  final Widget header, child;
  final int? deskCoverIndex;

  @override
  Widget build(BuildContext context) {
    if (!shelf) {
      final cover = deskCoverIndex;
      return CafeDeskBook(
        key: const ValueKey('cafe-original-book'),
        original: true,
        openSpread: true,
        modelCoverIndex: cover ?? 0,
        coverColor: cover == null ? null : bookCoverColor(cover),
        paper: const Color(0xfff7f1e6),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final view = LayoutBuilder(
      builder: (context, bounds) => SafeArea(
        minimum: EdgeInsets.fromLTRB(
          14,
          showRoom && bounds.maxHeight >= 560 ? 66 : 10,
          14,
          14,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xfff6edde),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: header,
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: CafeDeskBook(
                    original: true,
                    clothCover: true,
                    paper: const Color(0xfff4e7d4),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return showRoom
        ? ColoredBox(color: const Color(0x7040281b), child: view)
        : CafeDesk(child: view);
  }
}

const cafeReadingText = TextStyle(
  fontSize: 19,
  height: 1.8,
  color: Color(0xff3d2c21),
);

class CafeEditionText extends StatelessWidget {
  const CafeEditionText(
    this.text,
    this.citation, {
    super.key,
    this.textKey,
    this.mark,
    this.bookmarks = const CatalogBookmarkStore(),
  });

  final String text, citation;
  final Key? textKey;
  final PencilMark? mark;
  final CatalogBookmarkStore bookmarks;

  @override
  Widget build(BuildContext context) {
    final edition = originalReadingEdition(citation);
    final reading = originalHangulReading(text, citation);
    if (edition == null || reading == text) {
      return _cafeOriginalText(text, key: textKey, mark: mark);
    }
    return _CafeEditionToggle(
      key: ValueKey((edition, bookmarks)),
      edition: edition,
      bookmarks: bookmarks,
      original: text,
      reading: reading,
      textKey: textKey,
      mark: mark,
    );
  }
}

class _CafeEditionToggle extends StatefulWidget {
  const _CafeEditionToggle({
    super.key,
    required this.edition,
    required this.bookmarks,
    required this.original,
    required this.reading,
    this.textKey,
    this.mark,
  });

  final Uri edition;
  final CatalogBookmarkStore bookmarks;
  final String original, reading;
  final Key? textKey;
  final PencilMark? mark;

  @override
  State<_CafeEditionToggle> createState() => _CafeEditionToggleState();
}

class _CafeEditionToggleState extends State<_CafeEditionToggle> {
  late var _preference = _load();

  Future<bool> _load() => widget.bookmarks.loadHangulReading(widget.edition);

  Future<bool> _save(bool showReading) async {
    try {
      await widget.bookmarks.saveHangulReading(widget.edition, showReading);
      return showReading;
    } on Object {
      if (mounted) _showReadingMessage(context, '표기를 저장하지 못했어요. 다시 눌러 주세요.');
      return !showReading;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _preference,
    builder: (context, snapshot) {
      final busy = snapshot.connectionState != ConnectionState.done;
      if (busy && !snapshot.hasData && !snapshot.hasError) {
        return const SizedBox.shrink();
      }
      final showReading = snapshot.data ?? false;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    _preference = snapshot.hasError
                        ? _load()
                        : _save(!showReading);
                  }),
            child: Text(
              snapshot.hasError
                  ? '표기 다시 불러오기'
                  : showReading
                  ? '원래 표기'
                  : '한글 독음',
            ),
          ),
          _cafeOriginalText(
            showReading ? widget.reading : widget.original,
            key: widget.textKey,
            mark: widget.mark,
          ),
        ],
      );
    },
  );
}

Widget _cafeOriginalText(String text, {Key? key, PencilMark? mark}) {
  if (mark == null || !validOriginalRange(text, mark)) {
    return Text(text, key: key, style: cafeReadingText);
  }
  return Text.rich(
    TextSpan(
      children: [
        TextSpan(text: text.substring(0, mark.start)),
        TextSpan(
          text: text.substring(mark.start, mark.end),
          style: const TextStyle(
            decoration: TextDecoration.underline,
            decorationColor: Color(0xffb7873d),
            decorationThickness: 1.45,
          ),
        ),
        TextSpan(text: text.substring(mark.end)),
      ],
    ),
    key: key,
    style: cafeReadingText,
  );
}

({String title, String author})? _cafeWorkCredit(RegisteredOriginal original) {
  // Catalog records preserve the title and author before edition information.
  final fields = original.citation.split('\n').first.split(' · ');
  if (fields.length < 4 ||
      !fields
          .skip(2)
          .any((field) => RegisteredOriginal.webLink(field) != null)) {
    return null;
  }
  final title = originalWritingTitle(original);
  final author = fields[1].trim();
  if (title.isEmpty ||
      author.isEmpty ||
      RegisteredOriginal.webLink(author) != null) {
    return null;
  }
  return (title: title, author: author);
}

Future<bool> showCafeOriginal(
  BuildContext context, {
  required String title,
  required RegisteredOriginal original,
  String backLabel = '책상',
  bool canWrite = false,
  String writeLabel = '필사하기',
  PencilMark? lineBookmark,
  Future<bool> Function(PencilMark?)? onSaveLine,
  CatalogBookmarkStore bookmarks = const CatalogBookmarkStore(),
}) async {
  final text = original.text;
  final citation = original.citation;
  final credit = _cafeWorkCredit(original);
  final heading = credit?.title ?? title;
  final scene = OriginalScene.forOriginal(original);
  final body = GlobalKey<_CafeOriginalBodyState>();
  final route = cafeReadingRoute<bool>(
    (routeContext) => CafeReadingTable(
      key: const ValueKey('cafe-reading-original'),
      header: Stack(
        children: [
          PaperPanelHeader(
            heading,
            subtitle: credit?.author,
            backLabel: backLabel,
            allowWritingReturn: false,
          ),
          if (citation.trim().isNotEmpty || onSaveLine != null)
            PositionedDirectional(
              end: 0,
              top: 0,
              child: PopupMenuButton<String>(
                tooltip: '원문 더 보기',
                icon: const Icon(Icons.more_horiz),
                itemBuilder: (_) => [
                  if (onSaveLine != null)
                    const PopupMenuItem(
                      value: 'line',
                      child: Text('창가에 한 줄 남기기'),
                    ),
                  if (onSaveLine != null &&
                      body.currentState?._shownLine != null)
                    const PopupMenuItem(
                      value: 'clear-line',
                      child: Text('창가 쪽지 비우기'),
                    ),
                  if (citation.trim().isNotEmpty)
                    const PopupMenuItem(value: 'credit', child: Text('출처 정보')),
                ],
                onSelected: (action) {
                  switch (action) {
                    case 'line':
                      body.currentState?._chooseLine();
                    case 'clear-line':
                      unawaited(body.currentState?._saveLine(null));
                    case 'credit':
                      showOriginalCredit(routeContext, citation);
                  }
                },
              ),
            ),
        ],
      ),
      child: _CafeOriginalBody(
        key: body,
        lineBookmark: lineBookmark,
        onSaveLine: onSaveLine,
        text: text,
        citation: citation,
        scene: scene,
        heading: heading,
        bookmarks: bookmarks,
        onWrite: canWrite ? () => Navigator.of(routeContext).pop(true) : null,
        writeLabel: writeLabel,
      ),
    ),
    showRoom: false,
    approachingBook: true,
  );
  final write = await Navigator.of(context).push(route);
  await route.completed;
  return write ?? false;
}

class _CafeOriginalBody extends StatefulWidget {
  const _CafeOriginalBody({
    super.key,
    required this.text,
    required this.citation,
    required this.lineBookmark,
    required this.onSaveLine,
    required this.onWrite,
    required this.writeLabel,
    required this.scene,
    required this.heading,
    required this.bookmarks,
  });

  final String text, citation, heading;
  final OriginalScene? scene;
  final PencilMark? lineBookmark;
  final Future<bool> Function(PencilMark?)? onSaveLine;
  final VoidCallback? onWrite;
  final String writeLabel;
  final CatalogBookmarkStore bookmarks;

  @override
  State<_CafeOriginalBody> createState() => _CafeOriginalBodyState();
}

class _CafeOriginalBodyState extends State<_CafeOriginalBody> {
  final _scroll = ScrollController(keepScrollOffset: false);
  final _text = GlobalKey();
  final _viewport = GlobalKey();
  int? _restoreOffset;
  int _lastOffset = 0;
  bool _loading = true, _readFailed = false;
  bool _choosingLine = false, _savingLine = false;
  PencilMark? _selectedLine, _shownLine;

  void _chooseLine() {
    if (_choosingLine || _savingLine) return;
    setState(() => _choosingLine = true);
  }

  void _selectLine(TextSelection selection, SelectionChangedCause? _) {
    if (_savingLine || !_choosingLine) return;
    final range = PencilMark(selection.start, selection.end);
    setState(() {
      _selectedLine = CafeLineBookmark.accepts(widget.text, range)
          ? range
          : null;
    });
  }

  Future<void> _saveLine(PencilMark? range) async {
    final save = widget.onSaveLine;
    if (_savingLine || save == null) return;
    setState(() => _savingLine = true);
    final saved = await save(range);
    if (!mounted) return;
    setState(() {
      _savingLine = false;
      if (saved) {
        _shownLine = range;
        _choosingLine = false;
        _selectedLine = null;
      }
    });
    final message = !saved
        ? '창가 쪽지를 저장하지 못했어요. 다시 눌러 주세요.'
        : range == null
        ? '창가 쪽지를 비웠어요.'
        : '창가에 한 줄을 남겼어요.';
    _showReadingMessage(context, message);
  }

  @override
  void initState() {
    super.initState();
    final line = _shownLine = widget.lineBookmark;
    if (line == null) {
      unawaited(_load());
    } else {
      _loading = false;
      _restoreOffset = line.start;
      _scheduleRestore();
    }
  }

  Future<void> _load() async {
    try {
      final offset = await widget.bookmarks.loadCafeOriginalOffset(
        widget.text,
        widget.citation,
      );
      if (!mounted) return;
      _lastOffset = offset ?? 0;
      if (_lastOffset > 0) _restoreOffset = _lastOffset;
    } on Object {
      if (!mounted) return;
      _readFailed = true;
    }
    _loading = false;
    if (_restoreOffset != null) _scheduleRestore();
  }

  RenderParagraph? get _paragraph {
    RenderParagraph? paragraph;
    void visit(RenderObject render) {
      if (paragraph != null) return;
      if (render is RenderParagraph && render.hasSize) {
        paragraph = render;
      } else {
        render.visitChildren(visit);
      }
    }

    final render = _text.currentContext?.findRenderObject();
    if (render != null) visit(render);
    return paragraph;
  }

  void _scheduleRestore() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final offset = _restoreOffset;
      if (!mounted || offset == null || !_scroll.hasClients) return;
      final text = _paragraph;
      final viewport = _viewport.currentContext?.findRenderObject();
      final scroll = _scroll.position;
      if (text == null ||
          viewport is! RenderBox ||
          !scroll.hasContentDimensions) {
        return;
      }
      final caret = text.getOffsetForCaret(
        TextPosition(offset: offset),
        Rect.zero,
      );
      // Scroll offsets are in viewport coordinates, including during the
      // scaled entrance animation.
      final delta = viewport.globalToLocal(text.localToGlobal(caret)).dy;
      _scroll.jumpTo(
        (scroll.pixels + delta).clamp(
          scroll.minScrollExtent,
          scroll.maxScrollExtent,
        ),
      );
      _restoreOffset = null;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _remember() async {
    if (_loading ||
        _restoreOffset != null ||
        widget.lineBookmark != null ||
        _choosingLine ||
        _savingLine) {
      return;
    }
    final text = _paragraph;
    final viewport = _viewport.currentContext?.findRenderObject();
    if (text == null || viewport is! RenderBox) return;
    final top = text.globalToLocal(viewport.localToGlobal(Offset.zero)).dy;
    final offset = top <= 0
        ? 0
        : text.getPositionForOffset(Offset(0, top + 1)).offset;
    if (offset == _lastOffset) return;
    if (_readFailed) {
      _showReadingMessage(context, '읽던 위치를 불러오지 못했어요. 원문을 다시 열어 주세요.');
      return;
    }
    final previous = _lastOffset;
    _lastOffset = offset;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await widget.bookmarks.saveCafeOriginalOffset(
        widget.text,
        widget.citation,
        offset,
      );
    } on Object {
      if (_lastOffset != offset) return;
      _lastOffset = previous;
      if (messenger?.mounted ?? false) {
        messenger!.showSnackBar(
          const SnackBar(content: Text('읽던 위치를 저장하지 못했어요.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    return PopScope(
      canPop: !_savingLine,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_remember());
      },
      child: Column(
        children: [
          Expanded(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                if (_restoreOffset != null) _scheduleRestore();
                return false;
              },
              child: NotificationListener<ScrollEndNotification>(
                onNotification: (notification) {
                  if (notification.depth == 0 && _restoreOffset == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) unawaited(_remember());
                    });
                  }
                  return false;
                },
                child: ListView(
                  key: _viewport,
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 24, 17, 20),
                  children: [
                    KeyedSubtree(
                      key: const ValueKey('cafe-desk-source'),
                      child: _choosingLine
                          ? SelectableText(
                              widget.text,
                              key: const ValueKey('cafe-line-selection'),
                              style: cafeReadingText,
                              onSelectionChanged: _selectLine,
                            )
                          : SelectionArea(
                              child: CafeEditionText(
                                widget.text,
                                widget.citation,
                                textKey: _text,
                                bookmarks: widget.bookmarks,
                                mark: _shownLine,
                              ),
                            ),
                    ),
                    if (scene != null &&
                        (scene.hasContext || scene.illustration != null))
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: TranscriptionSceneNote(
                          scene: scene,
                          showHeading: scene.heading != widget.heading,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_choosingLine)
            PaperActionFooter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '창가에 둘 한 줄을 선택해 주세요.',
                      textAlign: TextAlign.center,
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _savingLine
                              ? null
                              : () => setState(() {
                                  _choosingLine = false;
                                  _selectedLine = null;
                                }),
                          child: const Text('취소'),
                        ),
                        FilledButton(
                          key: const ValueKey('cafe-save-line'),
                          onPressed: _savingLine || _selectedLine == null
                              ? null
                              : () => unawaited(_saveLine(_selectedLine)),
                          child: const Text('창가에 남기기'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else if (widget.onWrite case final write?)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 18, 14),
                child: FilledButton(
                  key: const ValueKey('cafe-reading-write'),
                  onPressed: _savingLine ? null : write,
                  child: Text(widget.writeLabel),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }
}

class CafeShelfWork extends StatelessWidget {
  const CafeShelfWork({
    super.key,
    required this.title,
    required this.subtitle,
    required this.illustration,
    this.excerpt,
    this.onTap,
  });

  final String title, subtitle;
  final String? excerpt, illustration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: const Color(0xfffbf2e0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
        side: const BorderSide(color: Color(0xffd4c1a5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            if (illustration case final artwork?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: WorkIllustration(artwork, width: 42, height: 42),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  illustration == null ? 12 : 0,
                  12,
                  12,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(subtitle, style: const TextStyle(color: muted)),
                    if (excerpt case final preview?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: brandInk, height: 1.5),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
