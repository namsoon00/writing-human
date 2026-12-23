import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../app_management.dart';
import '../data/library_controller.dart';
import '../data/library_search.dart';
import '../data/model.dart';
import '../data/writing_title.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'paper_word_text.dart';
import 'paper_search_field.dart';
import 'paper_keyboard.dart';
import 'search_completions.dart';
import 'book_details.dart';
import 'book_appearance.dart';
import 'bookshelf.dart';
import 'browser_motion_stub.dart'
    if (dart.library.js_interop) 'browser_motion_web.dart';
import 'shelf_organizer.dart';
import 'reading_details.dart';
import 'read_aloud_screen.dart';
import 'new_book_dialog.dart';

class CollectionSheet extends StatefulWidget {
  const CollectionSheet({
    super.key,
    required this.controller,
    required this.onRecord,
    required this.onResumeBook,
    this.initialBookId,
    required this.onNewWriting,
    required this.onNewBook,
    this.onPassage,
    this.onContentsPage,
    this.onArchiveBook,
    this.onBookOriginals,
    this.onSettings,
    this.appManagement,
    this.onCafe,
    this.onCalendar,
    this.onOpenWorks,
    this.onOpenSourceBook,
    this.dailySlip,
  });
  final LibraryController controller;
  final String? initialBookId;
  final ValueChanged<WritingRecord> onRecord;
  final ValueChanged<Book> onResumeBook;
  final ValueChanged<String> onNewWriting;
  final VoidCallback onNewBook;
  final VoidCallback? onSettings;
  final AppManagement? appManagement;
  final void Function(BuildContext context)? onOpenWorks;
  final void Function(BuildContext context, ShelfSourceBook book)?
  onOpenSourceBook;
  final Future<void> Function()? onCafe;
  final void Function(BuildContext)? onCalendar;
  final Widget? dailySlip;
  final ValueChanged<Passage>? onPassage;
  final ValueChanged<WritingPage>? onContentsPage;
  final ValueChanged<Book>? onArchiveBook, onBookOriginals;
  @override
  State<CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends State<CollectionSheet> {
  bool showSearch = false;
  ShelfFilter _shelfFilter = ShelfFilter.all;
  bool openingCafe = false;

  Future<void> _openCafe() async {
    if (openingCafe) return;
    setState(() => openingCafe = true);
    try {
      await widget.onCafe!();
    } finally {
      if (mounted) setState(() => openingCafe = false);
    }
  }

  late String? bookId = widget.initialBookId;
  String query = '';
  final searchField = TextEditingController();
  final searchFocus = FocusNode(debugLabel: 'collection search');
  final shelfScroll = ScrollController();
  bool shelfHasMore = false;

  @override
  void initState() {
    super.initState();
    shelfScroll.addListener(_updateShelfHasMore);
  }

  void _updateShelfHasMore() {
    final hasMore =
        shelfScroll.hasClients &&
        shelfScroll.position.hasContentDimensions &&
        shelfScroll.position.extentAfter > Bookshelf.trailingPadding + 1;
    if (hasMore != shelfHasMore) {
      setState(() => shelfHasMore = hasMore);
    }
  }

  void _scrollToMoreBooks() {
    if (showSearch ||
        !shelfHasMore ||
        !shelfScroll.hasClients ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final position = shelfScroll.position;
    // Keep part of the current view in sight as the next shelves appear.
    final distance = position.viewportDimension * .8;
    final target = (position.pixels + distance).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context) ||
        browserRequestsReducedMotion()) {
      shelfScroll.jumpTo(target);
    } else {
      shelfScroll.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  final scrollStorage = PageStorageBucket();
  LibraryController get c => widget.controller;

  void _clearSearch() {
    searchFocus.unfocus();
    searchField.clear();
    query = '';
    showSearch = false;
    _shelfFilter = ShelfFilter.all;
  }

  @override
  void dispose() {
    searchFocus.dispose();
    searchField.dispose();
    shelfScroll.removeListener(_updateShelfHasMore);
    shelfScroll.dispose();
    super.dispose();
  }

  Future<void> _rename(Book book) async {
    final controller = c;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => BookTitleDialog(title: book.title),
    );
    if (name != null && mounted && controller == c) {
      c.setBookTitle(book.id, name);
    }
  }

  Future<void> _deleteBook(Book book) async {
    final owner = c;
    final count = owner.library.volumePages(bookId: book.id).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('이 책을 삭제할까요?'),
        content: Text(
          '‘${book.title}’와 글 $count쪽을 휴지통으로 옮겨요.\n휴지통에서 책을 다시 복원할 수 있어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('휴지통으로 이동'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || owner != c) return;
    searchFocus.unfocus();
    final saved = await owner.trashBook(book.id);
    if (!mounted || owner != c) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('책을 휴지통으로 옮기지 못했어요. 다시 시도해 주세요.')),
      );
      return;
    }
    if (widget.initialBookId != null &&
        ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        bookId = null;
        _clearSearch();
      });
    }
  }

  Future<void> _renameWriting(WritingRecord record, String title) async {
    final owner = c;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => BookTitleDialog(title: title, isWriting: true),
    );
    if (name != null && mounted && c == owner) {
      owner.setRecordTitle(record.id, name);
    }
  }

  Future<void> _owner(Book book) async {
    final controller = c;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => BookOwnerDialog(owner: book.owner),
    );
    if (name != null && mounted && controller == c) {
      c.setBookOwner(book.id, name);
    }
  }

  Future<void> _showBookplate(Book book, String summary) =>
      Navigator.of(context).push<void>(
        paperPanelRoute(
          (_) => AnimatedBuilder(
            animation: c,
            builder: (_, _) {
              final current =
                  c.library.visibleBooks
                      .where((item) => item.id == book.id)
                      .firstOrNull ??
                  book;
              final details = c.detailsFor(current);
              final stockColor =
                  paperColors[current.paperIndex ?? c.library.style.paperIndex];
              return PaperPanel(
                color: stockColor,
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(
                        PaperLayout.pageGutter,
                        8,
                        PaperLayout.pageGutter,
                        0,
                      ),
                      child: PaperPanelHeader('장서표'),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Bookplate(
                          choice: details.bookplate,
                          stockColor: stockColor,
                          flower: details.pressedFlower,
                          title: current.title,
                          owner: current.owner,
                          summary: summary,
                          onOwner: () => _owner(current),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

  Widget _bookMenu(Book book, String summary, bool canSearch) {
    final favorite = c.library.style.favoriteBookIds.contains(book.id);
    return PopupMenuButton<VoidCallback>(
      tooltip: '책 더 보기',
      icon: const Icon(CupertinoIcons.ellipsis),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        if (canSearch)
          PopupMenuItem(value: _toggleSearch, child: const Text('이 책에서 찾기')),
        PopupMenuItem(value: () => _rename(book), child: const Text('책 이름 변경')),
        PopupMenuItem(
          value: () => _showBookplate(book, summary),
          child: const Text('장서표'),
        ),
        PopupMenuItem(
          value: () => c.toggleFavorite(book.id),
          child: Text(favorite ? '즐겨찾기 해제' : '즐겨찾기'),
        ),
        if (widget.onArchiveBook != null)
          PopupMenuItem(
            value: () => widget.onArchiveBook!(book),
            child: const Text('책 PDF 내보내기'),
          ),
        PopupMenuItem(
          value: () => _deleteBook(book),
          enabled: !c.saving,
          child: const Text('책 삭제'),
        ),
      ],
    );
  }

  Widget _bookActions(Book book) => PaperActionBar(
    children: [
      if (readAloudEnabled)
        TextButton.icon(
          onPressed: () => showReadAloud(
            context,
            library: c.library,
            book: book,
            color: panelPaperColor(paperColors[c.styleFor(book).paperIndex]),
          ),
          icon: const Icon(CupertinoIcons.speaker_2, size: 17),
          label: const Text('책 낭독'),
        ),
      TextButton.icon(
        onPressed: () => showBookAppearance(context, c, book.id),
        icon: const Icon(CupertinoIcons.paintbrush, size: 17),
        label: const Text('책 꾸미기'),
      ),
    ],
  );

  Widget _contentsHeader(Book book, String summary, int pageCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const InkMark(size: 10),
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      child: Text(
                        book.title,
                        style: const TextStyle(
                          fontSize: 28,
                          height: 1.4,
                          color: ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      summary,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: muted,
                      ),
                    ),
                    if (book.author.isNotEmpty)
                      Text(
                        '지은이 ${book.author}',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (MediaQuery.textScalerOf(context).scale(20) < 32) ...[
                const SizedBox(width: 18),
                ExcludeSemantics(
                  child: BookCover(
                    key: const ValueKey('contents-cover-preview'),
                    title: '',
                    width: 84,
                    variant: c.coverIndexFor(book),
                    details: c.detailsFor(book),
                    pageCount: pageCount,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _bookActions(book),
        ],
      ),
    );
  }

  Widget _resumeWriting(Book book, int number) => Padding(
    key: const ValueKey('contents-resume-footer'),
    padding: const EdgeInsets.fromLTRB(26, 8, 26, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 20),
        FilledButton.icon(
          key: const ValueKey('contents-resume-writing'),
          onPressed: () => widget.onResumeBook(book),
          icon: const Icon(CupertinoIcons.book, size: 19),
          label: Text('이어서 쓰기 · $number쪽', textAlign: TextAlign.center),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
        ),
      ],
    ),
  );

  Widget _contents(
    List<WritingRecord> records,
    List<WritingPage> pages,
    Book book,
    String summary,
  ) {
    final first = <String, ({WritingPage page, int number})>{};
    final byRecord = <String, List<WritingPage>>{};
    for (final (i, page) in pages.indexed) {
      first.putIfAbsent(page.recordId, () => (page: page, number: i + 1));
      (byRecord[page.recordId] ??= []).add(page);
    }
    final resumePage = c.resumePageForBook(book.id);
    final resumeIndex = pages.indexWhere((page) => page.id == resumePage?.id);
    final details = c.detailsFor(book);
    return LayoutBuilder(
      builder: (context, box) {
        final pinResume =
            box.maxHeight >= 360 &&
            !(MediaQuery.textScalerOf(context).scale(20) >= 40 &&
                box.maxHeight < 700);
        final hasResume = resumeIndex >= 0;
        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                key: ValueKey('book-contents-${book.id}'),
                padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
                itemCount:
                    records.length + 1 + (!pinResume && hasResume ? 1 : 0),
                itemBuilder: (_, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!showSearch)
                          _contentsHeader(book, summary, pages.length),
                        const Divider(height: 1, color: line),
                        Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: const Text(
                                  '목차',
                                  style: TextStyle(fontSize: 19),
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => widget.onNewWriting(book.id),
                              icon: const Icon(CupertinoIcons.plus, size: 16),
                              label: const Text('새 글'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
                            ),
                          ],
                        ),
                        if (records.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 22),
                            child: Text(
                              '아직 쓴 글이 없어요.',
                              style: TextStyle(color: muted),
                            ),
                          ),
                      ],
                    );
                  }
                  if (index > records.length) {
                    return _resumeWriting(book, resumeIndex + 1);
                  }
                  final record = records[index - 1];
                  final entry = first[record.id];
                  final resumed = record.id == resumePage?.recordId;
                  final title = writingTitle(
                    record,
                    byRecord[record.id] ?? const [],
                  );
                  return Column(
                    children: [
                      if (index > 1)
                        if (details.recordDivider.enabled)
                          RecordDivider(choice: details.recordDivider)
                        else
                          const Divider(height: 1, color: line),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Semantics(
                              selected: resumed,
                              label: resumed ? '이어서 쓰는 글' : null,
                              child: Material(
                                type: MaterialType.transparency,
                                borderRadius: BorderRadius.circular(4),
                                child: InkWell(
                                  key: ValueKey('contents-record-${record.id}'),
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: entry == null
                                      ? null
                                      : () {
                                          final open = widget.onContentsPage;
                                          if (open == null) {
                                            widget.onRecord(record);
                                          } else {
                                            open(entry.page);
                                          }
                                        },
                                  child: Stack(
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                          details.ribbon.enabled ? 26 : 4,
                                          14,
                                          4,
                                          14,
                                        ),
                                        child: LayoutBuilder(
                                          builder: (_, box) => Row(
                                            children: [
                                              ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  maxWidth: entry == null
                                                      ? box.maxWidth
                                                      : box.maxWidth * .72,
                                                ),
                                                child: Text(
                                                  title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 17,
                                                    height: 1.55,
                                                  ),
                                                ),
                                              ),
                                              if (entry != null) ...[
                                                const Expanded(
                                                  child: _ContentsLeader(),
                                                ),
                                                Text(
                                                  '${entry.number}',
                                                  key: ValueKey(
                                                    'contents-page-${record.id}',
                                                  ),
                                                  semanticsLabel:
                                                      '${entry.number}쪽',
                                                  style: const TextStyle(
                                                    color: muted,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (resumed && details.ribbon.enabled)
                                        Positioned(
                                          left: 0,
                                          top: 8,
                                          child: RibbonBookmark(
                                            width: 13,
                                            height: 32,
                                            choice: details.ribbon.copy(
                                              variant: 1,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          PopupMenuButton<VoidCallback>(
                            key: ValueKey('contents-writing-menu-${record.id}'),
                            enabled: c.saveError == null,
                            tooltip: '글 더 보기',
                            icon: const Icon(CupertinoIcons.ellipsis, size: 18),
                            onSelected: (action) => action(),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: () => _renameWriting(record, title),
                                child: const Text('글 이름 변경'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            if (pinResume && hasResume) _resumeWriting(book, resumeIndex + 1),
          ],
        );
      },
    );
  }

  void _toggleSearch() {
    setState(() {
      if (showSearch) {
        _clearSearch();
      } else {
        showSearch = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final book = c.library.visibleBooks
          .where((b) => b.id == bookId)
          .firstOrNull;
      final paperIndex = book?.paperIndex ?? c.library.style.paperIndex;
      final bookPaper = paperColors[paperIndex];
      final topLevel = bookId == null;
      final openWorks = topLevel ? widget.onOpenWorks : null;
      PaperNavigationScope.maybeOf(
        context,
      )?.name(context, topLevel ? '책장' : '목차');
      final volume = book == null
          ? const <WritingPage>[]
          : c.library.volumePages(bookId: book.id);
      final visibleRecordIds = volume.map((page) => page.recordId).toSet();
      final records = c.library.records
          .where((record) => visibleRecordIds.contains(record.id))
          .toList();
      final canSearch =
          topLevel || (records.isNotEmpty && widget.onPassage != null);
      const searchLabel = '책장 검색';
      final passages = showSearch && widget.onPassage != null
          ? LibraryPassages(c.library)
          : null;
      final searching = showSearch && query.trim().isNotEmpty;
      final mixedShelf =
          topLevel &&
          showSearch &&
          widget.onOpenSourceBook != null &&
          c.library.visibleBooks.isNotEmpty &&
          c.library.sourceBooks.isNotEmpty;
      final filter = mixedShelf ? _shelfFilter : ShelfFilter.all;
      final results = searching && filter != ShelfFilter.reading
          ? passages?.search(query, bookId: bookId).toList() ??
                const <Passage>[]
          : const <Passage>[];
      final summary = '${records.length}편 · ${volume.length}쪽';
      final personalShelf = Column(
        children: [
          if (topLevel && !showSearch)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PaperLayout.pageGutter,
              ),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final actionStyle = TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                  );
                  final newBook = TextButton.icon(
                    style: actionStyle,
                    onPressed: widget.onNewBook,
                    icon: const Icon(CupertinoIcons.plus, size: 15),
                    label: const Text('새 책'),
                  );
                  final actions = <Widget>[
                    if (widget.onCafe != null)
                      TextButton.icon(
                        style: actionStyle,
                        key: const ValueKey('open-cafe'),
                        onPressed: openingCafe ? null : _openCafe,
                        icon: Icon(
                          openingCafe
                              ? Icons.hourglass_empty
                              : Icons.local_cafe_outlined,
                          size: 17,
                        ),
                        label: Text(
                          openingCafe ? '카페 여는 중' : '필사 카페',
                          semanticsLabel: openingCafe ? '필사 카페 여는 중' : null,
                        ),
                      ),
                    if (widget.onCalendar != null)
                      TextButton.icon(
                        style: actionStyle,
                        key: const ValueKey('open-note-calendar'),
                        onPressed: () => widget.onCalendar!(context),
                        icon: const Icon(CupertinoIcons.calendar, size: 17),
                        label: const Text('달력'),
                      ),
                  ];
                  if (actions.length == 2 &&
                      bounds.maxWidth >= 280 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 18) {
                    return Row(
                      children: [
                        for (final action in [...actions, newBook])
                          Expanded(child: action),
                      ],
                    );
                  }
                  return PaperActionBar(primary: newBook, children: actions);
                },
              ),
            ),
          if (canSearch && showSearch)
            Padding(
              key: topLevel ? null : const ValueKey('collection-search'),
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: PaperSearchField(
                fieldKey: topLevel
                    ? const ValueKey('shelf-title-search')
                    : null,
                controller: searchField,
                focusNode: searchFocus,
                autofocus: true,
                dismissOnOutside: true,
                hint: '문장, 책, 날짜 찾기',
                onSubmitted: (_) => dismissPaperKeyboard(
                  focusNode: searchFocus,
                  controller: searchField,
                ),
                onChanged: (value) => setState(() => query = value),
              ),
            ),
          if (mixedShelf)
            Wrap(
              spacing: 8,
              children: [
                for (final kind in ShelfFilter.values)
                  TextButton(
                    onPressed: () {
                      if (shelfScroll.hasClients) shelfScroll.jumpTo(0);
                      setState(() => _shelfFilter = kind);
                    },
                    child: Semantics(
                      selected: filter == kind,
                      child: InkMarkedLabel(
                        visible: filter == kind,
                        emphasized: true,
                        child: Text(kind.label),
                      ),
                    ),
                  ),
              ],
            ),
          if (canSearch && showSearch)
            Flexible(
              child: SearchCompletions(
                controller: searchField,
                focusNode: searchFocus,
                options: (query) => {
                  if (topLevel)
                    ...searchCompletions(query, [
                      if (filter != ShelfFilter.reading)
                        for (final book in c.library.visibleBooks) book.title,
                      if (filter != ShelfFilter.writing)
                        for (final book in c.library.sourceBooks) ...[
                          book.title,
                          book.author,
                        ],
                    ]),
                  if (filter != ShelfFilter.reading)
                    ...?passages?.completions(query, bookId: bookId),
                },
                onSelected: (value) => setState(() => query = value),
              ),
            ),
          Expanded(
            key: const ValueKey('collection-results'),
            child: topLevel
                ? NotificationListener<ScrollMetricsNotification>(
                    onNotification: (_) {
                      _updateShelfHasMore();
                      return false;
                    },
                    child: Bookshelf(
                      key: query.trim().isEmpty
                          ? const PageStorageKey('books')
                          : ValueKey(query.trim().toLowerCase()),
                      controller: c,
                      scrollController: query.trim().isEmpty
                          ? shelfScroll
                          : null,
                      filter: filter,
                      query: query,
                      animateOpening: !showSearch,
                      allowPlacement: !showSearch,
                      dailySlip: showSearch ? null : widget.dailySlip,
                      onNewBook: showSearch ? null : widget.onNewBook,
                      writingMatches: results.isEmpty
                          ? null
                          : (
                              count: results.length,
                              builder: (_, i) => _passageTile(results[i]),
                            ),
                      onOpen: widget.onResumeBook,
                      onOpenSourceBook: widget.onOpenSourceBook == null
                          ? null
                          : (book) {
                              searchFocus.unfocus();
                              widget.onOpenSourceBook!(context, book);
                            },
                    ),
                  )
                : searching
                ? _results(results)
                : book == null
                ? const SizedBox.shrink()
                : _contents(records, volume, book, summary),
          ),
        ],
      );
      final sheet = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: PaperHeaderRow(
              children: [
                const PaperBackButton(),
                if (topLevel) ...[
                  if (!showSearch)
                    IconButton(
                      tooltip: '책장 정리',
                      onPressed: () => showShelfOrganizer(context, c),
                      icon: const Icon(
                        CupertinoIcons.slider_horizontal_3,
                        size: 19,
                      ),
                    ),
                  const Expanded(child: PaperPanelTitle('책장')),
                  if (!showSearch && widget.onSettings != null)
                    if (widget.appManagement case final management?)
                      AnimatedBuilder(
                        animation: management,
                        builder: (context, _) => IconButton(
                          tooltip: management.showAlert ? '설정 · 업데이트 가능' : '설정',
                          onPressed: widget.onSettings,
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(CupertinoIcons.gear, size: 20),
                              if (management.showAlert)
                                Positioned(
                                  top: -2,
                                  right: -2,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: brandInk,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    else
                      IconButton(
                        tooltip: '설정',
                        onPressed: widget.onSettings,
                        icon: const Icon(CupertinoIcons.gear, size: 20),
                      ),
                ] else if (book != null) ...[
                  const Spacer(),
                  if (showSearch)
                    IconButton(
                      tooltip: '이 책에서 찾기 닫기',
                      onPressed: _toggleSearch,
                      icon: const Icon(CupertinoIcons.xmark_circle, size: 19),
                    )
                  else ...[
                    if (widget.onBookOriginals != null)
                      TextButton.icon(
                        onPressed: () => widget.onBookOriginals!(book),
                        icon: const Icon(CupertinoIcons.quote_bubble, size: 16),
                        label: const PaperWordText('담은 원문'),
                      ),
                    _bookMenu(book, summary, canSearch),
                  ],
                ],
                if (topLevel && canSearch)
                  IconButton(
                    tooltip: showSearch ? '$searchLabel 닫기' : searchLabel,
                    onPressed: _toggleSearch,
                    icon: Icon(
                      showSearch
                          ? CupertinoIcons.xmark_circle
                          : CupertinoIcons.search,
                      size: 19,
                    ),
                  ),
                if (!volume.any((p) => p.id == c.library.activePageId))
                  const PaperWritingReturn(),
              ],
            ),
          ),
          if (openWorks == null)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Divider(height: 1),
            ),
          Expanded(child: personalShelf),
          if (c.saveError != null)
            TextButton(
              onPressed: c.retrySave,
              child: const Text(
                '저장 실패 · 다시 시도',
                style: TextStyle(color: burgundy),
              ),
            ),
          if (openWorks != null)
            PaperActionFooter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PaperLayout.pageGutter,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: showSearch ? 0 : constraints.maxWidth / 2 + 24,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            key: const ValueKey('bookshelf-open-works'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                            ),
                            onPressed: () {
                              if (ModalRoute.isCurrentOf(context) != true) {
                                return;
                              }
                              if (!dismissPaperKeyboard(
                                focusNode: searchFocus,
                                controller: searchField,
                              )) {
                                return;
                              }
                              openWorks(context);
                            },
                            child: Semantics(
                              label: '작품 둘러보기',
                              excludeSemantics: true,
                              child: const Wrap(
                                alignment: WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  Text('작품'),
                                  Wrap(
                                    alignment: WrapAlignment.end,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 4,
                                    children: [
                                      Text('둘러보기'),
                                      Icon(CupertinoIcons.arrow_right),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!showSearch &&
                          (c.library.visibleBooks.isNotEmpty ||
                              c.library.sourceBooks.isNotEmpty) &&
                          shelfHasMore)
                        IconButton(
                          key: const ValueKey('bookshelf-scroll-more'),
                          tooltip: '아래 책 더 보기',
                          onPressed: _scrollToMoreBooks,
                          icon: const Icon(
                            CupertinoIcons.chevron_down,
                            size: 16,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
      return PageStorage(
        bucket: scrollStorage,
        child: PaperPanel(
          color: book == null ? const Color(0xfff7f2e8) : bookPaper,
          grainOpacity: book == null
              ? panelGrainOpacity
              : paperGrainOpacity[paperIndex],
          child: book == null
              ? sheet
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    BookBinding(choice: c.detailsFor(book).binding),
                    sheet,
                  ],
                ),
        ),
      );
    },
  );

  Widget _results(List<Passage> results) => results.isEmpty
      ? const Center(child: Text('일치하는 글이 없어요.'))
      : ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          itemCount: results.length,
          separatorBuilder: (_, _) => const Divider(color: line, height: 1),
          itemBuilder: (_, index) => _passageTile(results[index]),
        );

  Widget _passageTile(Passage passage) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 8),
    title: Text(passage.excerpt, maxLines: 3, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      [
        '${passage.label} · ${passage.page.number}쪽',
        ?passage.page.writtenOn,
      ].join('\n'),
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: const Icon(CupertinoIcons.chevron_right, size: 13, color: muted),
    onTap: () => widget.onPassage!(passage),
  );
}

class _ContentsLeader extends StatelessWidget {
  const _ContentsLeader();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 6),
    child: ExcludeSemantics(
      child: SizedBox(height: 6, child: CustomPaint(painter: _LeaderDots())),
    ),
  );
}

class _LeaderDots extends CustomPainter {
  const _LeaderDots();

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = muted.withValues(alpha: .64);
    for (var x = 3.0; x < size.width - 2; x += 5) {
      canvas.drawCircle(Offset(x, size.height / 2), .75, dot);
    }
  }

  @override
  bool shouldRepaint(_LeaderDots oldDelegate) => false;
}
