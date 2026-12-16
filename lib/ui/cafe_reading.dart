import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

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
}) => PageRouteBuilder<T>(
  opaque: !showRoom,
  transitionDuration: const Duration(milliseconds: 190),
  reverseTransitionDuration: const Duration(milliseconds: 150),
  pageBuilder: (context, _, _) => Scaffold(
    backgroundColor: showRoom ? Colors.transparent : const Color(0xff553c2c),
    body: builder(context),
  ),
  transitionsBuilder: (context, animation, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: animation, child: child),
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
    this.bookmarks = const CatalogBookmarkStore(),
  });

  final String text, citation;
  final Key? textKey;
  final CatalogBookmarkStore bookmarks;

  @override
  Widget build(BuildContext context) {
    final edition = originalReadingEdition(citation);
    final reading = originalHangulReading(text, citation);
    if (edition == null || reading == text) {
      return Text(text, key: textKey, style: cafeReadingText);
    }
    return _CafeEditionToggle(
      key: ValueKey((edition, bookmarks)),
      edition: edition,
      bookmarks: bookmarks,
      original: text,
      reading: reading,
      textKey: textKey,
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
  });

  final Uri edition;
  final CatalogBookmarkStore bookmarks;
  final String original, reading;
  final Key? textKey;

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
          Text(
            showReading ? widget.reading : widget.original,
            key: widget.textKey,
            style: cafeReadingText,
          ),
        ],
      );
    },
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
  CatalogBookmarkStore bookmarks = const CatalogBookmarkStore(),
}) async {
  final text = original.text;
  final citation = original.citation;
  final credit = _cafeWorkCredit(original);
  final heading = credit?.title ?? title;
  final scene = OriginalScene.forOriginal(original);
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
          if (citation.trim().isNotEmpty)
            PositionedDirectional(
              end: 0,
              top: 0,
              child: PopupMenuButton<String>(
                tooltip: '원문 더 보기',
                icon: const Icon(Icons.more_horiz),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'credit', child: Text('출처 정보')),
                ],
                onSelected: (_) => showOriginalCredit(routeContext, citation),
              ),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _CafeOriginalBody(
              text: text,
              citation: citation,
              scene: scene,
              heading: heading,
              bookmarks: bookmarks,
            ),
          ),
          if (canWrite)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 18, 14),
                child: FilledButton(
                  key: const ValueKey('cafe-reading-write'),
                  onPressed: () => Navigator.of(routeContext).pop(true),
                  child: Text(writeLabel),
                ),
              ),
            ),
        ],
      ),
    ),
    showRoom: false,
  );
  final write = await Navigator.of(context).push(route);
  await route.completed;
  return write ?? false;
}

class _CafeOriginalBody extends StatefulWidget {
  const _CafeOriginalBody({
    required this.text,
    required this.citation,
    required this.scene,
    required this.heading,
    required this.bookmarks,
  });

  final String text, citation, heading;
  final OriginalScene? scene;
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

  @override
  void initState() {
    super.initState();
    unawaited(_load());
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
      final delta =
          text.localToGlobal(caret).dy - viewport.localToGlobal(Offset.zero).dy;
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
    if (_loading || _restoreOffset != null) return;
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
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_remember());
      },
      child: SelectionArea(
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
                  child: CafeEditionText(
                    widget.text,
                    widget.citation,
                    textKey: _text,
                    bookmarks: widget.bookmarks,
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
