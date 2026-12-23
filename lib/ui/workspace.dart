import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../app_management.dart';
import '../data/library_controller.dart';
import '../data/writing_title.dart';
import '../data/library_search.dart';
import '../data/model.dart';
import '../data/original_photo_store.dart';
import '../sync/coordinator.dart';
import '../source/source_recommendations.dart';
import '../source/daily_transcription.dart';
import '../source/first_transcription.dart';
import '../source/source_intake.dart';
import '../source/originals.dart';
import '../source/source_platform.dart';
import 'source_import_sheet.dart';
import 'notebook_photo_import.dart';
import 'source_reading.dart';
import 'source_search.dart';
import '../source/page_originals.dart';
import 'collection_sheet.dart';
import 'note_calendar.dart';
import 'editor.dart';
import 'daily_transcription_slip.dart';
import 'daily_transcription_preview.dart';
import 'writing_sound.dart';
import 'new_book_dialog.dart';
import 'first_book_page.dart';
import 'paper.dart';
import 'paper_panel.dart';
import 'paper_word_text.dart';
import 'paper_tool.dart';
import 'paper_selection_menu.dart';
import 'paper_keyboard.dart';
import 'read_aloud_screen.dart';
import 'tools_screen.dart';
import 'writing_chrome.dart';
import 'page_turn.dart';
import 'paper_swipe.dart';
import 'pages_sheet.dart';
import 'book_front_cover.dart';
import 'book_details.dart';
import 'page_read_preview.dart';
import 'archive_sheet.dart';
import '../cafe/cafe_home.dart';
import '../cafe/cafe_checkpoint.dart';
import '../cafe/cafe_visit.dart';
import '../cafe/cafe_space.dart';
import 'cafe_screen.dart';
import 'cafe_desk.dart';
import 'cafe_focus_header.dart';
import 'cafe_stroke_review.dart';

const _deskRecordPrefix = 'cafe-desk-';

typedef _SavedOriginal = ({
  String? bookId,
  RegisteredOriginal? original,
  bool startWriting,
  String? transcriptionPageId,
});

enum _BookLeaf { frontCover, bookplate, backCover }

class Workspace extends StatefulWidget {
  const Workspace({
    super.key,
    required this.controller,
    this.sync,
    this.sourceIntake,
  });
  final LibraryController controller;
  final SyncCoordinator? sync;
  final SourceIntake? sourceIntake;
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> with WidgetsBindingObserver {
  LibraryController get c => widget.controller;
  final editorFocus = FocusNode();
  final _appManagement = AppManagement();
  final _selectionDock = PaperSelectionDock();
  Size? _unobscuredViewport;
  final _pageTurn = PageTurnController();
  final _cafePageTurn = PageTurnController();
  PaperSound? _pageAudio;
  ({String bookId, String anchor, _BookLeaf leaf})? _bookLeaf;
  Book? get _leafBook {
    final target = _bookLeaf;
    if (target == null || target.anchor != page.id) return null;
    return c.library.visibleBooks
        .where((book) => book.id == target.bookId)
        .firstOrNull;
  }

  _BookLeaf? get _visibleLeaf => _leafBook == null ? null : _bookLeaf?.leaf;
  late WritingPage draft = _blank();
  late bool fresh = c.library.pages.isEmpty;
  bool userFresh = false;
  ({WritingPage page, RegisteredOriginal original})? _guidedDraft;
  final _dailyChoice =
      ValueNotifier<({DateTime date, int choice, RegisteredOriginal? picked})>((
        date: _localDay(),
        choice: 0,
        picked: null,
      ));
  bool _startingDaily = false;

  String? draftBookId;
  bool _pageNavigationBusy = false;
  int _directPageChange = 0;
  bool _openingFromPanel = false;
  bool _editorComposing = false;
  bool _showToolsInputNotice = false;
  ({String recordId, CafeSpaceStore room, CafeSeat seat})? _cafeFocus;
  PageRoute<void>? _cafeNotebookRoute;
  final _cafeNotebookUpdates = ValueNotifier(0);
  bool _openingCafeDesk = false;
  bool _reviewOpening = false;
  PaperTool _paperTool = PaperTool.writing;
  ({String pageId, int offset, int request})? _reveal;
  int _revealRequest = 0;
  ({String pageId, int request})? _firstPageView;
  int _firstPageRequest = 0;

  late final SourceIntake _intake = widget.sourceIntake ?? createSourceIntake();
  StreamSubscription<void>? _incomingEvents;
  IncomingSource? _incoming;
  SourcePhoto? _recoveredPhoto;
  final _shownShares = <String>{};
  bool _readingSource = false;
  bool _sourceBusy = false, _pollingSources = false, _pollAgain = false;
  bool _checkedPhotoRecovery = false;
  PageRoute<void>? _activePanel;
  Route<dynamic>? _sourceRoute;
  Future<void>? _sheetClosed;
  LibraryController? _sheetOwner;
  PaperNavigation? _navigation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (kIsWeb &&
        !editorFocus.hasFocus &&
        MediaQuery.viewInsetsOf(context).bottom == 0) {
      _unobscuredViewport = MediaQuery.sizeOf(context);
    }
    final next = PaperNavigationScope.maybeOf(context);
    if (_navigation != next) {
      _navigation?.canReturnToWriting = null;
      _navigation = next;
      next?.canReturnToWriting = _canReturnToWriting;
      next?.currentWritingPageId = () => page.id;
    }
  }

  Future<bool> _canReturnToWriting() async {
    final owner = c;
    if (_appManagement.installing || _accountLocked || !_canLeaveInput()) {
      return false;
    }
    await owner.settled;
    return mounted &&
        c == owner &&
        !_appManagement.installing &&
        !_accountLocked &&
        !_editorComposing &&
        !c.composing &&
        owner.saveError == null;
  }

  Future<void> _finishWritingNavigation() async {
    final navigation = _navigation;
    if (navigation != null) {
      await navigation.returnToWriting();
      return;
    }
    // Embedded Workspace tests/hosts may not install the app-wide observer.
    // Only dismiss this owner's known exploration route, respecting its guard.
    final panel = _activePanel;
    if (await _canReturnToWriting() &&
        panel?.isCurrent == true &&
        _sheetOwner == c) {
      await panel!.navigator?.maybePop();
    }
  }

  bool get _accountLocked =>
      (widget.sync?.accountMismatch ?? false) ||
      (widget.sync?.signInRequired == true && c.library.sync.accountId != null);

  List<WritingPage> get _volumePages {
    final current = page;
    if (fresh) return [current];
    final pages = c.library.volumePages(
      bookId: book?.id,
      recordId: current.recordId,
    );
    return pages.any((p) => p.id == current.id) ? pages : [current];
  }

  bool _hasOriginal(WritingPage page) =>
      page.guidedOriginalId != null ||
      page.originalSlip != null ||
      page.passages.isNotEmpty;

  // Let the live editor restore the reference and saved position after the
  // turn, including when the reference is on the sheet being turned away.
  bool _needsDirectTurn(WritingPage target, {WritingPage? from}) =>
      target.scroll > 0 &&
      !_hasOriginal(target) &&
      (from == null || !_hasOriginal(from));

  bool _canLeaveInput({String message = '입력을 마친 뒤 쪽을 넘겨 주세요.'}) {
    if (!_editorComposing && !c.composing) return true;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    return false;
  }

  Future<void> _navigatePage(
    Future<void> Function() action, {
    bool paperTurn = true,
  }) async {
    if (_pageNavigationBusy || _accountLocked || !_canLeaveInput()) return;
    final owner = c, origin = page.id;
    final previousLeaf = _visibleLeaf;
    _blur();
    setState(() => _pageNavigationBusy = true);
    try {
      await owner.settled;
      if (!mounted ||
          c != owner ||
          page.id != origin ||
          _accountLocked ||
          editorFocus.hasFocus ||
          c.composing) {
        return;
      }
      if (c.saveError != null) return;
      await action();
      if (_cafeNotebookRoute != null && mounted) _cafeNotebookUpdates.value++;
      if (!paperTurn &&
          mounted &&
          c == owner &&
          (page.id != origin || previousLeaf != _visibleLeaf)) {
        setState(() => _directPageChange++);
      }
      await owner.settled;
      if (paperTurn &&
          mounted &&
          c == owner &&
          !_accountLocked &&
          owner.saveError == null &&
          c.library.style.pageSound &&
          (page.id != origin || previousLeaf != _visibleLeaf)) {
        _pageAudio?.play(() {
          final state = WidgetsBinding.instance.lifecycleState;
          return mounted &&
              c == owner &&
              !_accountLocked &&
              (state == null || state == AppLifecycleState.resumed) &&
              c.library.style.pageSound;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _pageNavigationBusy = false);
        if (_cafeNotebookRoute != null) _cafeNotebookUpdates.value++;
      }
    }
  }

  void _updatePageSound() {
    if (c.library.style.pageSound && !_accountLocked) {
      _pageAudio ??= PaperSound.pageTurn();
    } else {
      _closePageSound();
    }
  }

  void _closePageSound() {
    final audio = _pageAudio;
    _pageAudio = null;
    if (audio != null) unawaited(audio.dispose());
  }

  Future<void> _openPage(
    String id, {
    bool paperTurn = true,
    bool startAtTop = false,
    bool inCafe = false,
  }) => _navigatePage(() async {
    final target = c.library.pages.where((p) => p.id == id).firstOrNull;
    if (target == null) return;
    if (inCafe && _cafeNotebookRoute?.isCurrent != true) return;
    final samePage = page.id == id;
    if (samePage &&
        !fresh &&
        _visibleLeaf == null &&
        _firstPageView == null &&
        !startAtTop) {
      return;
    }
    setState(() {
      _bookLeaf = null;
      fresh = false;
      userFresh = false;
      _guidedDraft = null;
      _firstPageView = startAtTop
          ? (pageId: id, request: ++_firstPageRequest)
          : null;
      if (startAtTop) _reveal = null;
      if (_cafeFocus case (
        room: final room,
        seat: final seat,
        :final recordId,
      ) when inCafe && target.recordId != recordId) {
        _cafeFocus = (recordId: target.recordId, room: room, seat: seat);
      }
    });
    if (!samePage) c.openPage(id);
  }, paperTurn: paperTurn);

  Future<void> _openPassage(Passage passage, {bool paperTurn = true}) =>
      _navigatePage(() async {
        final id = passage.page.id;
        final target = c.library.pages.where((p) => p.id == id).firstOrNull;
        if (target == null) return;
        final offset = passage.offset;
        setState(() {
          _bookLeaf = null;
          fresh = false;
          userFresh = false;
          _guidedDraft = null;
          _firstPageView = null;
          _reveal = offset != null && target.text == passage.page.text
              ? (pageId: id, offset: offset, request: ++_revealRequest)
              : null;
        });
        if (c.library.activePageId != id) c.openPage(id);
      }, paperTurn: paperTurn);

  Future<void> _openCover({bool back = false, bool paperTurn = true}) =>
      _navigatePage(() async {
        final currentBook = book;
        if (currentBook == null) return;
        if (back && _volumePages.last.id != page.id) {
          c.openPage(_volumePages.last.id);
        }
        _showBookLeaf(
          currentBook,
          back ? _BookLeaf.backCover : _BookLeaf.frontCover,
        );
      }, paperTurn: paperTurn);

  void _showBookLeaf(Book book, _BookLeaf leaf) {
    setState(() => _bookLeaf = (bookId: book.id, anchor: page.id, leaf: leaf));
  }

  Future<void> _openBookFromStart(Book book) async {
    final first = c.library.volumePages(bookId: book.id).firstOrNull;
    if (first == null) {
      await _newWriting(book.id);
    } else {
      await _openPage(first.id, startAtTop: true);
    }
  }

  Future<void> _resumeBook(Book book, {bool paperTurn = true}) async {
    if (!c.library.visibleBooks.any((entry) => entry.id == book.id)) return;
    final target = c.resumePageForBook(book.id);
    if (target == null) {
      await _newWriting(book.id);
    } else {
      await _openPage(target.id, paperTurn: paperTurn);
    }
  }

  Future<void> _stepPage(int step) async {
    final leafBook = _leafBook;
    if (leafBook != null) {
      switch (_visibleLeaf) {
        case _BookLeaf.frontCover:
          if (step < 0) return;
          if (c.detailsFor(leafBook).bookplate.enabled) {
            await _navigatePage(() async {
              _showBookLeaf(leafBook, _BookLeaf.bookplate);
            });
          } else {
            await _openBookFromStart(leafBook);
          }
        case _BookLeaf.bookplate:
          if (step < 0) {
            await _navigatePage(() async {
              _showBookLeaf(leafBook, _BookLeaf.frontCover);
            });
          } else {
            await _openBookFromStart(leafBook);
          }
        case _BookLeaf.backCover:
          if (step < 0) await _openPage(page.id);
        case null:
          break;
      }
      return;
    }
    final pages = _volumePages;
    final index = pages.indexWhere((p) => p.id == page.id);
    if (index < 0) return;
    final target = index + step;
    if (target < 0) {
      final currentBook = book;
      if (currentBook != null) {
        if (c.detailsFor(currentBook).bookplate.enabled) {
          await _navigatePage(() async {
            _showBookLeaf(currentBook, _BookLeaf.bookplate);
          });
        } else {
          await _openCover();
        }
      }
    } else if (target >= pages.length) {
      if (fresh || book == null) {
        await _appendPage();
      } else {
        await _openCover(back: true);
      }
    } else {
      await _openPage(pages[target].id);
    }
  }

  Future<bool> _commitTurn(bool forward) async {
    final owner = c, id = page.id, previousLeaf = _visibleLeaf;
    await _stepPage(forward ? 1 : -1);
    return mounted &&
        c == owner &&
        (page.id != id || previousLeaf != _visibleLeaf);
  }

  Future<void> _appendPage({
    bool addAfterDraft = true,
    bool paperTurn = true,
    bool inCafe = false,
  }) => _navigatePage(() async {
    if (inCafe && _cafeNotebookRoute?.isCurrent != true) return;
    final desk =
        _cafeNotebookRoute != null && _cafeFocus?.recordId == page.recordId;
    if (fresh) {
      if (draftBookId == null) return;
      // Explicitly adding a page is intent to keep blank pages as well.
      fresh = false;
      userFresh = false;
      _bookLeaf = null;
      final prepared = desk && _guidedDraft?.page.id == draft.id
          ? _guidedDraft
          : null;
      if (prepared != null) _guidedDraft = null;
      c.saveDraft(
        prepared?.page ?? draft,
        bookId: draftBookId,
        keepBlank: true,
        title: prepared == null
            ? null
            : originalWritingTitle(prepared.original),
        originals: prepared == null ? const [] : [prepared.original],
      );
      if (!addAfterDraft) return;
      await c.settled;
      if (!mounted || c.saveError != null) return;
    }
    _bookLeaf = null;
    c.addPage(continueOriginal: desk);
  }, paperTurn: paperTurn);
  WritingPage _blank() => WritingPage(
    id: const Uuid().v4(),
    recordId: const Uuid().v4(),
    number: 1,
  );
  WritingPage get page => fresh
      ? draft
      : c.library.activePage ?? c.library.pages.lastOrNull ?? draft;
  WritingRecord? get record =>
      c.library.records.where((r) => r.id == page.recordId).firstOrNull;
  Book? get book => c.library.visibleBooks
      .where((b) => b.id == (record?.bookId ?? (fresh ? draftBookId : null)))
      .firstOrNull;

  int get _coverVariant => c.coverIndexFor(book);

  WritingStyle _paperStyle(Book? book) => c.styleFor(book);

  PaperTool _toolFor(WritingStyle style) =>
      style.bookDetails.pencil.enabled ? _paperTool : PaperTool.writing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _incomingEvents = _intake.incomingChanges.listen((_) => _pollSources());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _pollSources();
        unawaited(_appManagement.refreshOnResume());
      }
    });
    c.addListener(_changed);
    widget.sync?.addListener(_changed);
    _updatePageSound();
  }

  @override
  void didUpdateWidget(Workspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      oldWidget.sync?.removeListener(_changed);
      c.addListener(_changed);
      widget.sync?.addListener(_changed);
      editorFocus.unfocus();
      _paperTool = PaperTool.writing;

      _cafeFocus = null;
      _bookLeaf = null;
      _reveal = null;
      _firstPageView = null;
      fresh = c.library.pages.isEmpty;
      userFresh = false;
      draft = _blank();
      _guidedDraft = null;
      _dailyChoice.value = (date: _localDay(), choice: 0, picked: null);
      draftBookId = null;
      _closePageSound();
      _updatePageSound();
    }
  }

  void _changed() {
    if (!mounted) return;
    _updatePageSound();
    setState(() {
      if (fresh && !userFresh && c.library.activePage != null) fresh = false;
      if (_accountLocked) {
        _cafeFocus = null;
      }
      if (_accountLocked || _leafBook == null) _bookLeaf = null;
      if (_accountLocked || _reveal?.pageId != page.id) _reveal = null;
      if (_accountLocked || _firstPageView?.pageId != page.id) {
        _firstPageView = null;
      }
    });
    if ((widget.sync?.accountMismatch ?? false) ||
        (widget.sync?.signInRequired ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  void dispose() {
    if (_navigation?.canReturnToWriting == _canReturnToWriting) {
      _navigation?.canReturnToWriting = null;
      _navigation?.currentWritingPageId = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    _incomingEvents?.cancel();
    if (widget.sourceIntake == null) _intake.dispose();
    c.removeListener(_changed);
    widget.sync?.removeListener(_changed);
    _cafeNotebookUpdates.dispose();
    _dailyChoice.dispose();
    _selectionDock.dispose();
    _appManagement.dispose();
    editorFocus.dispose();
    _closePageSound();
    super.dispose();
  }

  void _dismissWritingKeyboard() {
    if (!_editorComposing && !c.composing) _blur();
  }

  void _blur() {
    if (_editorComposing || c.composing) return;
    dismissPaperKeyboard(focusNode: editorFocus, dismissUnfocused: true);
    c.setEditorState(focused: false, isComposing: _editorComposing);
  }

  static DateTime _localDay() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _refreshDaily() {
    final date = _localDay();
    if (date != _dailyChoice.value.date) {
      _dailyChoice.value = (date: date, choice: 0, picked: null);
    }
  }

  DailyTranscription get _todayTranscription {
    final date = _localDay();
    final selection = _dailyChoice.value;
    return DailyTranscription.forDay(
      c.library,
      date,
      selection.date == date ? selection.choice : 0,
      picked: selection.date == date ? selection.picked : null,
    );
  }

  void _anotherDaily() {
    _refreshDaily();
    final selection = _dailyChoice.value;
    _dailyChoice.value = (
      date: selection.date,
      choice: selection.choice + 1,
      picked: null,
    );
  }

  Future<void> _browseDailyCatalog(BuildContext shelfContext) async {
    final route = ModalRoute.of(shelfContext);
    if (route?.isCurrent != true ||
        _readingSource ||
        _sourceBusy ||
        _accountLocked ||
        _startingDaily ||
        _todayTranscription.pageId != null ||
        !_canLeaveInput()) {
      return;
    }
    final owner = c;
    final origin = page.id;
    final date = _localDay();
    bool current() =>
        mounted &&
        c == owner &&
        !_accountLocked &&
        page.id == origin &&
        _localDay() == date &&
        owner.saveError == null &&
        shelfContext.mounted &&
        route?.isCurrent == true;

    _readingSource = true;
    _blur();
    try {
      await owner.settled;
      if (!shelfContext.mounted || !current()) return;
      final choice = await showSourceSearch(
        shelfContext,
        _paperStyle(book),
        _intake,
        catalogSelectionLabel: '이 구절 고르기',
        shelfLibrary: owner,
      );
      if (!current() || choice == null) return;
      final entry = _todayTranscription;
      if (entry.pageId != null) return;
      final text = choice.text?.trim();
      final citation = choice.citation?.trim();
      if (text == null ||
          text.isEmpty ||
          citation == null ||
          citation.isEmpty) {
        return;
      }
      final picked = RegisteredOriginal(
        entry.original.id,
        text,
        citation: citation,
      );
      if (!RegisteredOriginal.validList([picked])) return;
      _dailyChoice.value = (
        date: date,
        choice: _dailyChoice.value.choice,
        picked: picked,
      );
    } finally {
      _readingSource = false;
    }
  }

  bool _canUseBlankPage(WritingPage target) =>
      target.text.isEmpty &&
      target.notebookPhoto == null &&
      target.handwriting.isEmpty &&
      target.guidedOriginalId == null &&
      target.originalSlip == null &&
      !target.passages.any((passage) => passageOriginal(passage) != null);

  void _prepareGuidedDraft(
    WritingPage next,
    RegisteredOriginal original, {
    String? bookId,
  }) {
    draft = next;
    draftBookId = bookId;
    fresh = true;
    userFresh = true;
    _guidedDraft = (page: c.attachedPage(next, original), original: original);
    _bookLeaf = null;
    _paperTool = PaperTool.writing;
    _firstPageView = null;
  }

  void _startFirstExample() {
    if (!fresh ||
        userFresh ||
        _guidedDraft != null ||
        c.saving ||
        c.saveError != null ||
        !_canLeaveInput()) {
      return;
    }
    setState(() => _prepareGuidedDraft(draft, firstExampleOriginal));
    _focusTranscription(c, draft.id);
  }

  void _startFirstBlank() {
    if (!fresh ||
        userFresh ||
        c.saving ||
        c.saveError != null ||
        _accountLocked ||
        !_canLeaveInput()) {
      return;
    }
    setState(() {
      _prepareBlankDraft(null);
      _paperTool = PaperTool.writing;
    });
    _focusTranscription(c, draft.id);
  }

  Future<void> _bindFirstBook() async {
    if (_accountLocked || !_canLeaveInput()) return;
    final owner = c;
    final target = record;
    final pageId = page.id;
    if (target == null || target.bookId != null) return;
    _blur();
    await owner.settled;
    bool current() =>
        mounted &&
        c == owner &&
        !_accountLocked &&
        page.id == pageId &&
        owner.library.visibleBooks.isEmpty;
    if (!mounted ||
        !current() ||
        owner.saveError != null ||
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    await Navigator.of(context).push<bool>(
      paperPanelRoute(
        (_) => FirstBookPage(
          onSave: (title, cover) async {
            if (!current() || owner.composing || editorFocus.hasFocus) {
              return false;
            }
            return owner.saveFirstBookForRecord(target.id, title, cover);
          },
        ),
      ),
    );
  }

  Widget _firstExamplePaper(WritingStyle style) {
    final ready = c.saveError == null && !c.saving && !_accountLocked;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 440;
        final inset = box.maxWidth < 350 ? 12.0 : 20.0;
        final handwriting = writingTextStyle(
          style.fontIndex,
          size: box.maxWidth < 350 ? 18 : 20,
          useDevelopmentTypeface: style.useDevelopmentTypeface,
          color: penColors[style.penIndex],
        ).copyWith(height: 1.85);
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: inset, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, box.maxHeight - 16),
            ),
            child: Align(
              alignment: const Alignment(0, -.30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PaperWordText(
                      firstExampleOriginal.text,
                      key: const ValueKey('first-example-passage'),
                      textAlign: TextAlign.center,
                      style: handwriting,
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    const PaperWordText(
                      '김영랑 · 돌담에 속삭이는 햇발',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 14),
                    ),
                    SizedBox(height: compact ? 8 : 14),
                    Image.asset(
                      firstExampleIllustration,
                      key: const ValueKey('first-example-illustration'),
                      width: compact ? 112 : 144,
                      height: compact ? 84 : 108,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    SizedBox(height: compact ? 8 : 18),
                    TextButton(
                      key: const ValueKey('first-example-start'),
                      onPressed: ready ? _startFirstExample : null,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('필사하기', style: TextStyle(fontSize: 18)),
                              SizedBox(width: 6),
                              Icon(CupertinoIcons.chevron_right, size: 13),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(width: 78, height: 1, color: line),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _firstExampleActions() {
    final ready = c.saveError == null && !c.saving && !_accountLocked;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              key: const ValueKey('first-example-own-original'),
              onPressed: ready ? () => _source() : null,
              child: const PaperWordText('다른 원문', textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(
            height: 18,
            child: VerticalDivider(color: line, width: 1),
          ),
          Expanded(
            child: TextButton(
              key: const ValueKey('first-example-blank'),
              onPressed: ready ? _startFirstBlank : null,
              child: const PaperWordText(
                '빈 종이에 쓰기',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dailyShelfSlip(LibraryController owner) => ListenableBuilder(
    listenable: Listenable.merge([owner, _dailyChoice]),
    builder: (context, _) {
      if (c != owner || _accountLocked) return const SizedBox.shrink();
      final entry = _todayTranscription;
      final resumePage = owner.library.pages
          .where((page) => page.id == entry.pageId)
          .firstOrNull;
      final record = owner.library.records
          .where((record) => record.id == resumePage?.recordId)
          .firstOrNull;
      final destination = owner.library.visibleBooks
          .where((book) => book.id == record?.bookId)
          .firstOrNull;
      final enabled = !owner.saving && owner.saveError == null;
      return DailyTranscriptionSlip(
        destinationLabel: resumePage == null
            ? null
            : destination?.title ?? '책에 담기 전의 글',
        entry: entry,
        onWrite: enabled ? () => unawaited(_openDailyPreview(context)) : null,
        onAnother: enabled && entry.hasAnother ? _anotherDaily : null,
        onBrowse: enabled && entry.pageId == null
            ? () => unawaited(_browseDailyCatalog(context))
            : null,
      );
    },
  );

  Future<void> _openDailyPreview(BuildContext shelfContext) async {
    if (_startingDaily || _accountLocked || !_canLeaveInput()) return;
    _refreshDaily();
    final owner = c;
    final shelf = ModalRoute.of(shelfContext);
    if (shelf?.isCurrent != true || owner.saveError != null || owner.saving) {
      return;
    }
    if (_todayTranscription.pageId != null) {
      await _startDailyTranscription();
      return;
    }
    final date = _localDay();
    final origin = page.id;
    var choice = _dailyChoice.value;
    var entry = _todayTranscription;
    final route = paperPanelRoute<bool>(
      (context) => StatefulBuilder(
        builder: (context, update) => DailyTranscriptionPreview(
          entry: entry,
          onWrite: () => Navigator.of(context).pop(true),
          onAnother: entry.hasAnother
              ? () => update(() {
                  choice = (
                    date: date,
                    choice: choice.choice + 1,
                    picked: null,
                  );
                  entry = DailyTranscription.forDay(
                    owner.library,
                    date,
                    choice.choice,
                  );
                })
              : null,
        ),
      ),
    );
    final confirmed = await Navigator.of(shelfContext).push(route);
    await route.completed;
    if (confirmed != true ||
        !mounted ||
        c != owner ||
        _accountLocked ||
        shelf?.isCurrent != true ||
        page.id != origin ||
        _localDay() != date ||
        owner.saveError != null) {
      return;
    }
    final current = DailyTranscription.forDay(
      owner.library,
      date,
      choice.choice,
      picked: choice.picked,
    );
    if (current.pageId != null ||
        !sameOriginalCopy(current.original, entry.original)) {
      return;
    }
    _dailyChoice.value = choice;
    await _startDailyTranscription();
  }

  Future<void> _startDailyTranscription() async {
    if (_startingDaily || _accountLocked || !_canLeaveInput()) return;
    _refreshDaily();
    final owner = c;
    final route = _activePanel;
    if (route == null) return;
    final origin = page;
    bool canStart() =>
        mounted &&
        c == owner &&
        !_accountLocked &&
        owner.saveError == null &&
        route.isCurrent;
    if (!canStart()) return;
    _startingDaily = true;
    try {
      final entry = _todayTranscription;
      final pending = _guidedDraft;
      final canReuse =
          _visibleLeaf == null &&
          (pending == null ||
              (fresh &&
                  pending.page.id == origin.id &&
                  DailyTranscription.isForDay(
                    pending.original.id,
                    _localDay(),
                  ))) &&
          _canUseBlankPage(origin);
      final selectedBook =
          book ??
          owner.library.activeBook ??
          owner.library.visibleBooks.lastOrNull;
      String? opened;
      await _navigatePage(() async {
        if (!canStart()) return;
        final currentEntry = _todayTranscription;
        if (!sameOriginalCopy(currentEntry.original, entry.original)) return;
        final existing = currentEntry.pageId;
        if (existing != null) {
          if (page.id != existing) {
            if (!owner.library.pages.any((page) => page.id == existing)) return;
            fresh = false;
            userFresh = false;
            _guidedDraft = null;
            owner.openPage(existing);
          }
          opened = existing;
        } else {
          final next = canReuse ? origin : _blank();
          final destination =
              canReuse && owner.library.pages.any((p) => p.id == origin.id)
              ? record?.bookId
              : selectedBook?.id;
          setState(
            () =>
                _prepareGuidedDraft(next, entry.original, bookId: destination),
          );
          opened = next.id;
        }
        if (opened != null) {
          setState(() {
            _bookLeaf = null;
            _cafeFocus = null;
            _firstPageView = null;
          });
        }
      }, paperTurn: false);
      final target = opened;
      if (target == null || !canStart() || page.id != target) return;
      route.navigator!.pop();
      await route.completed;
      if (!mounted || c != owner || _accountLocked || page.id != target) return;
      _focusTranscription(owner, target);
    } finally {
      _startingDaily = false;
    }
  }

  void _edit(
    String id,
    String text,
    int base,
    int extent,
    double scroll, {
    WritingInk? ink,
    HandwritingSample? handwriting,
  }) {
    final existing = c.library.pages.any((p) => p.id == id);
    final example = fresh && _guidedDraft?.page.id == id ? _guidedDraft : null;
    if (existing && example != null) {
      if (text.isEmpty) return;
      fresh = false;
      _guidedDraft = null;
      c.editPage(
        id,
        text,
        base,
        extent,
        scroll,
        fromEditor: true,
        ink: ink,
        initialOriginal: example.original,
        handwriting: handwriting,
      );
      return;
    }
    if (!existing) {
      if (text.isEmpty) return;
      if (draftBookId == null && example == null && !userFresh) return;
      var next = (example?.page ?? draft).edited(
        ink: ink ?? _paperStyle(book).ink,
        text: text,
        base: base,
        extent: extent,
        scroll: scroll,
      );
      if (handwriting != null) {
        next = next.withDetails(
          handwriting: [...next.handwriting, handwriting],
        );
      }
      // Same page ID/key on both sides of this first save: keep the live IME.
      fresh = false;
      _guidedDraft = null;
      c.saveDraft(
        next,
        bookId: draftBookId,
        title: example == null ? null : originalWritingTitle(example.original),
        originals: example == null ? const [] : [example.original],
        keepWithoutBook: draftBookId == null,
        fromEditor: true,
      );
    } else {
      if (c.library.activePageId != id || !c.library.writing) c.openPage(id);
      c.editPage(
        id,
        text,
        base,
        extent,
        scroll,
        fromEditor: true,
        ink: ink,
        handwriting: handwriting,
      );
    }
  }

  Future<void> _newWriting(String bookId) => _navigatePage(() async {
    if (!c.library.visibleBooks.any((book) => book.id == bookId)) {
      return;
    }
    setState(() => _prepareBlankDraft(bookId));
  }, paperTurn: false);

  void _prepareBlankDraft(String? bookId) {
    _bookLeaf = null;
    draft = _blank();
    _guidedDraft = null;
    draftBookId = bookId;
    fresh = true;
    userFresh = true;
  }

  Future<void> _openPanel(
    Widget child, {
    Color color = paper,
    bool sheet = false,
  }) {
    final route = sheet
        ? paperSheetRoute<void>((_) => child)
        : paperPanelRoute<void>((_) => child, color: color);
    _activePanel = route;
    _sheetClosed = route.completed.then((_) {});
    _sheetOwner = c;
    return Navigator.of(context).push<void>(route);
  }

  Future<void> _afterSheet(Future<void> Function() action) async {
    final closed = _sheetClosed;
    final owner = _sheetOwner;
    final panel = _activePanel;
    if (owner != c || panel?.isCurrent != true || _accountLocked) return;
    panel!.navigator!.pop();
    await closed;
    if (mounted && c == owner && !_accountLocked) await action();
  }

  Future<void> _openPageFromPanel(
    ModalRoute<dynamic>? route,
    LibraryController? owner,
    Future<void> Function() open, {
    bool keepParent = false,
  }) async {
    if (_openingFromPanel ||
        _pageNavigationBusy ||
        owner != c ||
        _accountLocked ||
        route?.isCurrent != true) {
      return;
    }
    _openingFromPanel = true;
    final cafeSession = _cafeNotebookRoute != null ? _cafeFocus : null;
    try {
      // Update the hidden editor before the outgoing panel reveals it.
      await open();
      if (cafeSession != null && mounted && c == owner && c.saveError == null) {
        setState(
          () => _cafeFocus = (
            recordId: page.recordId,
            room: cafeSession.room,
            seat: cafeSession.seat,
          ),
        );
        _cafeNotebookUpdates.value++;
      }
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && c == owner && !_accountLocked && route!.isCurrent) {
        route.navigator!.pop();
        if (!keepParent && route != _sourceRoute) {
          await _finishWritingNavigation();
        }
      }
    } finally {
      _openingFromPanel = false;
    }
  }

  Future<void> _openFromCollection(Future<void> Function() open) {
    final panel = _activePanel;
    final owner = _sheetOwner;
    return _openPageFromPanel(panel, owner, () async {
      await open();
      if (!mounted ||
          c != owner ||
          panel?.isCurrent != true ||
          _accountLocked ||
          _editorComposing ||
          c.composing ||
          c.saveError != null ||
          _cafeFocus == null) {
        return;
      }
      setState(() => _cafeFocus = null);
    });
  }

  void _collection({String? initialBookId}) {
    if (!_canLeaveInput()) return;
    _blur();
    final owner = c;
    final worksPosition = WorksShelfPosition();
    if (initialBookId == null) {
      _refreshDaily();
      c.convertLegacyNotebook();
    }
    _openPanel(
      CollectionSheet(
        initialBookId: initialBookId,
        controller: c,
        onResumeBook: (book) =>
            _openFromCollection(() => _resumeBook(book, paperTurn: false)),
        onRecord: (r) {
          final pages = c.library.pages.where((p) => p.recordId == r.id);
          if (pages.isEmpty) return;
          final id =
              pages
                  .where((p) => p.id == c.library.activePageId)
                  .firstOrNull
                  ?.id ??
              pages.last.id;
          _openFromCollection(() => _openPage(id, paperTurn: false));
        },
        onNewWriting: (bookId) {
          _openFromCollection(() => _newWriting(bookId));
        },
        onNewBook: _createBook,
        onContentsPage: (page) =>
            _openFromCollection(() => _openPage(page.id, paperTurn: false)),
        onBookOriginals: (book) => _showOriginals(bookDetails: book),
        onPassage: (passage) =>
            _openFromCollection(() => _openPassage(passage, paperTurn: false)),
        onArchiveBook: (book) =>
            _afterSheet(() => _archive(selectedBook: book)),
        onSettings: _settings,
        appManagement: _appManagement,
        onCafe: _openCafeDesk,
        onCalendar: initialBookId == null
            ? (context) => _openNoteCalendar(context, owner)
            : null,
        onOpenWorks: initialBookId == null
            ? (context) =>
                  unawaited(_browseWorks(context, owner, worksPosition))
            : null,
        onOpenSourceBook: initialBookId == null
            ? (context, book) => unawaited(
                _browseWorks(context, owner, worksPosition, shelfBook: book),
              )
            : null,
        dailySlip: _dailyShelfSlip(c),
      ),
    );
  }

  Future<void> _openNoteCalendar(
    BuildContext parent,
    LibraryController owner, {
    DateTime? date,
    Future<void> Function(String pageId)? cafeOpenPage,
  }) async {
    if (!await _canReturnToWriting() || !parent.mounted || c != owner) return;
    final origin = ModalRoute.of(parent);
    final route = paperPanelRoute<String>(
      (_) => NoteCalendar(
        controller: owner,
        initialDate: date,
        onOpenPage: (context, id) async {
          if (!await _canReturnToWriting() || !context.mounted || c != owner) {
            return;
          }
          if (cafeOpenPage != null) {
            if (ModalRoute.isCurrentOf(context) == true) {
              Navigator.pop(context, id);
            }
            return;
          }
          await _openPageFromPanel(ModalRoute.of(context), owner, () async {
            await _openPage(id, paperTurn: false);
            if (mounted &&
                page.id == id &&
                _cafeFocus != null &&
                _cafeNotebookRoute == null) {
              setState(() => _cafeFocus = null);
            }
          });
        },
      ),
    );
    final selected = await Navigator.of(parent).push(route);
    await route.completed;
    if (selected != null &&
        mounted &&
        c == owner &&
        origin?.isCurrent == true) {
      await cafeOpenPage?.call(selected);
    }
  }

  Future<void> _reviewNoteSchedules(String pageId) async {
    if (!_canLeaveInput()) return;
    _blur();
    final owner = c;
    if (!await _canReturnToWriting() || !mounted || owner != c) return;
    final current = owner.library.pages
        .where((p) => p.id == pageId)
        .firstOrNull;
    if (current == null || page.id != pageId) return;
    final entries = pendingNoteSchedules(owner.library, current);
    if (entries.isEmpty &&
        !owner.library.noteSchedules.any(
          (entry) => !entry.deleted && entry.pageId == pageId,
        )) {
      return;
    }
    final date = await Navigator.of(context).push(
      paperPanelRoute<String>(
        (_) => NoteScheduleReview(
          controller: owner,
          pageId: pageId,
          entries: entries,
        ),
      ),
    );
    if (date != null && mounted && c == owner) {
      await _openNoteCalendar(context, owner, date: DateTime.parse(date));
    }
  }

  Future<void> _browseWorks(
    BuildContext shelfContext,
    LibraryController owner,
    WorksShelfPosition position, {
    ShelfSourceBook? shelfBook,
  }) async {
    final route = _activePanel;
    if (!shelfContext.mounted ||
        route?.isCurrent != true ||
        !_canLeaveInput()) {
      return;
    }
    final sourceBook = book;
    final origin = page.id;
    Future<bool?> savePassage(String text, String citation) =>
        _saveShelfPassage(owner, sourceBook?.id, text, citation);
    final request = shelfBook == null
        ? showSourceSearch(
            shelfContext,
            _paperStyle(sourceBook),
            _intake,
            worksPosition: position,
            onShelfPassage: savePassage,
            shelfLibrary: owner,
          )
        : openShelfSourceBook(
            shelfContext,
            shelfBook,
            owner,
            onCollect: savePassage,
          );
    final choice = await request;
    final text = choice?.text;
    if (!mounted ||
        c != owner ||
        route?.isCurrent != true ||
        _accountLocked ||
        owner.saveError != null ||
        page.id != origin ||
        text == null) {
      return;
    }
    final original = RegisteredOriginal(
      const Uuid().v4(),
      text,
      citation: choice?.citation ?? '',
      registeredAt: DateTime.now().millisecondsSinceEpoch,
    );
    if (!RegisteredOriginal.validList([original])) return;
    final next = fresh && _guidedDraft == null ? draft : _blank();
    await _openFromCollection(
      () => _navigatePage(() async {
        setState(
          () => _prepareGuidedDraft(next, original, bookId: sourceBook?.id),
        );
      }, paperTurn: false),
    );
    if (mounted &&
        c == owner &&
        route?.isCurrent == false &&
        page.id == next.id) {
      _focusTranscription(owner, next.id);
    }
  }

  WritingPage? _cafeNotebookPage(
    LibraryController owner,
    String? bookId, {
    String? dailyId,
    bool formerDesk = false,
  }) {
    if (bookId != null && dailyId == null && !formerDesk) {
      return owner.resumePageForBook(bookId);
    }
    final library = owner.library;
    final recordIds = library.records
        .where((record) {
          if (record.bookId != bookId) return false;
          final id = record.id;
          if (dailyId != null) {
            return id == dailyId || id.startsWith('$dailyId-');
          }
          return id.startsWith(_deskRecordPrefix) ||
              CafeEditorial.isDailyRecord(id) ||
              DailyTranscription.isOriginalId(id);
        })
        .map((record) => record.id)
        .toSet();
    final active = library.activePage;
    return active != null && recordIds.contains(active.recordId)
        ? active
        : library.pages.reversed
              .where((page) => recordIds.contains(page.recordId))
              .firstOrNull;
  }

  WritingPage _dailyCafeDraft(Library library, String dateId) {
    final occupied = library.records.map((record) => record.id).toSet();
    final purged = library.purgedPageIds.toSet();
    var id = dateId;
    for (
      var suffix = 2;
      occupied.contains(id) || purged.contains('$id-page');
      suffix++
    ) {
      id = '$dateId-$suffix';
    }
    return WritingPage(id: '$id-page', recordId: id, number: 1);
  }

  Future<CafeSpaceStore> _openCafeRoom(LibraryController owner) async {
    final store = owner.store;
    if (store is! CafeSpaceStoreProvider) return MemoryCafeSpaceStore();
    return (store as CafeSpaceStoreProvider).openSpaceStore(
      widget.sync?.context.account?.userId ??
          owner.library.sync.accountId ??
          'local',
    );
  }

  Future<void> _openCafeDesk({bool fromWriting = false}) async {
    final panel = fromWriting ? null : _activePanel;
    final owner = c;
    final session = _cafeFocus;
    bool sameOwner() => mounted && c == owner && !_accountLocked;
    bool current() =>
        sameOwner() &&
        (fromWriting
            ? ModalRoute.isCurrentOf(context) == true
            : panel?.isCurrent == true);
    if (_openingCafeDesk ||
        _pageNavigationBusy ||
        !current() ||
        !_canLeaveInput()) {
      return;
    }
    _openingCafeDesk = true;
    try {
      _blur();
      if (!fromWriting) {
        // Present the bookshelf button's pending state before preparing the room.
        await WidgetsBinding.instance.endOfFrame;
        if (!current()) return;
      }
      await owner.settled;
      if (!current() || !_canLeaveInput()) return;
      if (owner.saveError != null) {
        _sourceNotice('글을 저장하지 못했어요. ‘다시 저장’을 눌러 주세요.');
        return;
      }
      final room = fromWriting && session != null
          ? session.room
          : await _openCafeRoom(owner);
      if (!current()) return;
      final now = DateTime.now();
      _refreshDaily();
      final dailyEntry = _todayTranscription;
      final sentence = CafeSentence(
        dailyEntry.original.id,
        '오늘의 필사',
        dailyEntry.original.text,
        sourceCitation: dailyEntry.original.citation,
      );
      final dailyPage = owner.library.pages
          .where((p) => p.id == dailyEntry.pageId)
          .firstOrNull;
      final worksPosition = WorksShelfPosition();
      final readingPage = fromWriting && session?.recordId == page.recordId
          ? page
          : _cafeNotebookPage(
                  owner,
                  owner.library.activeBook?.id,
                  formerDesk: true,
                ) ??
                _cafeNotebookPage(owner, null, formerDesk: true) ??
                _cafeNotebookPage(
                  owner,
                  LibraryController.legacyNotebookId,
                  formerDesk: true,
                ) ??
                dailyPage;
      final restoredBook = readingPage == null
          ? null
          : owner.library.records
                .where((record) => record.id == readingPage.recordId)
                .firstOrNull
                ?.bookId;
      RegisteredOriginal? deskOriginal(WritingPage? current) {
        if (current == null) return null;
        if (current.id == _guidedDraft?.page.id) return _guidedDraft?.original;
        return current.passages.map(passageOriginal).nonNulls.firstOrNull ??
            owner.library.pages.reversed
                .where(
                  (p) =>
                      p.recordId == current.recordId &&
                      p.number < current.number,
                )
                .expand((p) => p.passages)
                .map(passageOriginal)
                .nonNulls
                .firstOrNull;
      }

      String savedDeskWriting(WritingPage? current) {
        if (current == null) return '';
        final saved = owner.library.pages
            .where((p) => p.id == current.id)
            .firstOrNull;
        final text = saved?.text.trim() ?? '';
        return text.isNotEmpty
            ? text
            : owner.library.pages.reversed
                      .where(
                        (p) =>
                            p.recordId == current.recordId &&
                            p.number < current.number &&
                            p.text.trim().isNotEmpty,
                      )
                      .firstOrNull
                      ?.text
                      .trim() ??
                  '';
      }

      var writingText = savedDeskWriting(readingPage);
      var deskPreviewPageId = readingPage?.id;
      final initialSeat = fromWriting ? session?.seat : null;
      final readingOriginal = deskOriginal(readingPage);
      var deskPreview = (
        title: (readingOriginal?.text ?? sentence.text) == sentence.text
            ? '오늘의 문장'
            : '원문',
        text: readingOriginal?.text ?? sentence.text,
        citation: readingOriginal?.citation ?? sentence.citation,
      );
      String? deskPageId;
      String? deskSelection;
      CafeSentence? deskPageSource;

      bool isOpenDeskPage(String? bookId, CafeSentence? chosen) =>
          deskPageId == page.id &&
          deskSelection == bookId &&
          (chosen == null || identical(deskPageSource, chosen));

      bool belongsToNotebook(WritingPage target, String? bookId) =>
          owner.library.records.any(
            (record) => record.id == target.recordId && record.bookId == bookId,
          );

      WritingPage? resumeDeskPage(String? bookId, CafeSentence? chosen) {
        if (isOpenDeskPage(bookId, chosen)) return page;
        final visible = owner.library.pages
            .where((item) => item.id == deskPreviewPageId)
            .firstOrNull;
        if (visible != null && belongsToNotebook(visible, bookId)) {
          final original = deskOriginal(visible);
          if (chosen == null ||
              (original?.text == chosen.text &&
                  original?.citation == chosen.citation)) {
            return visible;
          }
        }
        if (chosen != null && chosen.id != sentence.id) return null;
        if (dailyPage != null &&
            (chosen?.id == sentence.id ||
                belongsToNotebook(dailyPage, bookId))) {
          return dailyPage;
        }
        return _cafeNotebookPage(owner, bookId, dailyId: chosen?.id);
      }

      late final PageRoute<void> route;
      bool roomCurrent() => sameOwner() && route.isCurrent;
      Future<bool> startWriting(
        CafeSeat seat,
        String? bookId, [
        CafeSentence? chosen,
        WritingPage? restoredPage,
        bool resumeEmptyNotebook = false,
        RegisteredOriginal? archived,
      ]) async {
        if (!roomCurrent() ||
            !_canLeaveInput() ||
            owner.saveError != null ||
            (bookId != null &&
                !owner.library.visibleBooks.any((book) => book.id == bookId))) {
          return false;
        }
        final space = await room.load();
        if (!roomCurrent()) return false;
        final selected = chosen ?? sentence;
        if (resumeEmptyNotebook ||
            restoredPage != null ||
            !isOpenDeskPage(bookId, chosen)) {
          final resume = resumeEmptyNotebook || archived != null
              ? null
              : restoredPage ?? resumeDeskPage(bookId, chosen);
          final target = await _prepareCafeWriting(
            owner,
            room,
            seat,
            resume,
            bookId,
            selected,
            now,
            source: archived,
            preserveSourceId: archived != null,
          );
          if (target == null || !roomCurrent()) return false;
        }
        if (!roomCurrent() || owner.saveError != null) return false;
        final openedBookId = book?.id;
        if (!space.hasNotebookChoice || space.selectedBookId != openedBookId) {
          await room.save(space.withNotebook(openedBookId));
        }
        if (!roomCurrent()) return false;
        await _showCafeNotebook(owner, route.navigator!, space.deskPen);
        if (!sameOwner()) return false;
        final currentPage = page;
        deskPageId = currentPage.id;
        deskPreviewPageId = currentPage.id;
        deskSelection = book?.id;
        final latestSpace = await room.load();
        if (!sameOwner()) return false;
        final selectedPen = CafeDeskPen.values.firstWhere(
          (p) => p.writingPreset == owner.styleFor(book).penPreset,
        );
        final nextSpace = latestSpace
            .withNotebook(deskSelection)
            .withDeskPen(selectedPen);
        if (nextSpace.selectedBookId != latestSpace.selectedBookId ||
            nextSpace.deskPen != latestSpace.deskPen) {
          await room.save(nextSpace);
        }
        deskPageSource = chosen;
        writingText = savedDeskWriting(currentPage);
        final original = deskOriginal(currentPage);
        if (original != null) {
          deskPreview = (
            title: original.text == sentence.text ? '오늘의 문장' : '원문',
            text: original.text,
            citation: original.citation,
          );
        }
        _cafeNotebookUpdates.value++;
        return true;
      }

      CafeNotebookVisit? currentNotebook() {
        if (!sameOwner() ||
            _cafeNotebookRoute == null ||
            !identical(_cafeFocus?.room, room)) {
          return null;
        }
        final current = page;
        final isSaved = owner.library.pages.any(
          (saved) => saved.id == current.id,
        );
        final original = isSaved ? null : deskOriginal(current);
        return (
          bookId: book?.id,
          pageId: isSaved ? current.id : null,
          source: original == null
              ? null
              : CafeSentence(
                  current.recordId,
                  '원문',
                  original.text,
                  sourceCitation: original.citation,
                ),
        );
      }

      Future<void> resumeNotebook(
        CafeSeat seat,
        CafeNotebookVisit visit,
      ) async {
        final id = visit.pageId;
        if (id == null) {
          await startWriting(seat, visit.bookId, visit.source, null, true);
          return;
        }
        final target = owner.library.pages
            .where((item) => item.id == id)
            .firstOrNull;
        if (target == null || !belongsToNotebook(target, visit.bookId)) {
          return;
        }
        await startWriting(seat, visit.bookId, null, target);
      }

      final roomUpdates = Listenable.merge([owner, _cafeNotebookUpdates]);
      route = paperPanelRoute<void>(
        (_) => AnimatedBuilder(
          animation: roomUpdates,
          builder: (context, _) => CafeScreen(
            deskOnly: true,
            books: owner.library.visibleBooks,
            notebookLibrary: owner,
            coverIndexFor: owner.coverIndexFor,
            onNotebookChanged: (bookId) {
              if (!sameOwner()) return;
              deskPageId = null;
              deskPageSource = null;
              deskSelection = bookId;
              final selected = _cafeNotebookPage(owner, bookId);
              deskPreviewPageId = selected?.id;
              writingText = savedDeskWriting(selected);
              final original = deskOriginal(selected);
              deskPreview = (
                title: original == null || original.text == sentence.text
                    ? '오늘의 문장'
                    : '원문',
                text: original?.text ?? sentence.text,
                citation: original?.citation ?? sentence.citation,
              );
              _cafeNotebookUpdates.value++;
            },
            initialBookId: restoredBook,
            dailySentence: sentence,
            spaceStore: room,
            resumeVisit: !fromWriting,
            notebookUpdates: roomUpdates,
            currentNotebook: currentNotebook,
            onResumeNotebook: resumeNotebook,
            initialSeat: initialSeat ?? CafeSeat.window,
            deskBookmark: writingText.isNotEmpty,
            deskWriting: writingText,
            preparedOriginal: deskPreview,
            showWritingReturn: !fromWriting,
            saveFailed: owner.saveError != null,
            onRetry: _retrySave,
            onLeave: () {
              if (roomCurrent()) route.navigator?.pop();
            },
            onOpenCalendar: (context) => _openNoteCalendar(
              context,
              owner,
              cafeOpenPage: (id) async {
                if (!roomCurrent()) return;
                final target = owner.library.pages
                    .where((p) => p.id == id)
                    .firstOrNull;
                if (target == null) return;
                final bookId = owner.library.records
                    .where((r) => r.id == target.recordId)
                    .firstOrNull
                    ?.bookId;
                await startWriting(CafeSeat.window, bookId, null, target);
              },
            ),
            onBrowseWorks: (context, destination) async {
              final source = await showSourceSearch(
                context,
                owner.library.style,
                _intake,
                worksPosition: worksPosition,
                onShelfPassage: (text, citation) =>
                    _saveShelfPassage(owner, destination, text, citation),
                shelfLibrary: owner,
                stayInApp: true,
              );
              final text = source?.text?.trim();
              if (!roomCurrent() || text == null || text.isEmpty) return null;
              return (
                sentence: CafeSentence(
                  'desk-source',
                  '원문',
                  text,
                  sourceCitation: source?.citation ?? '',
                ),
                write: true,
              );
            },
            onWrite: startWriting,
            canResumeWriting: (bookId, chosen) =>
                savedDeskWriting(resumeDeskPage(bookId, chosen)).isNotEmpty,
            onTranscribe: (seat, bookId, chosen) =>
                startWriting(seat, bookId, chosen),
            onSavePassage: (bookId, text, citation) =>
                _saveShelfPassage(owner, bookId, text, citation),
            onTools: (bookId) => _openCafeTools(owner, bookId),
            onDeskPenChanged: (bookId, pen) async {
              if (!roomCurrent() || owner.saveError != null) return false;
              owner.setWritingTools(
                bookId,
                BookWritingTools(pen: pen.writingPreset),
              );
              await owner.settled;
              return roomCurrent() && owner.saveError == null;
            },
            onChooseDeskPen: (deskContext, pen, bookId) async {
              final book = owner.library.visibleBooks
                  .where((book) => book.id == bookId)
                  .firstOrNull;
              final ink = owner.styleFor(book).penIndex;
              final choice = paperPanelRoute<({CafeDeskPen pen, int ink})>(
                (_) => CafeDeskPenChoice(pen: pen, ink: ink),
              );
              final picked = await Navigator.of(deskContext).push(choice);
              await choice.completed;
              if (picked == null || !roomCurrent()) return null;
              if (ink != picked.ink || pen != picked.pen) {
                owner.setWritingTools(
                  bookId,
                  BookWritingTools(
                    color: picked.ink,
                    pen: picked.pen.writingPreset,
                  ),
                );
                await owner.settled;
              }
              return owner.saveError == null && roomCurrent()
                  ? picked.pen
                  : null;
            },
            onSavedOriginals: (seat, destination) async {
              if (!roomCurrent() || owner.saveError != null) return;
              final originals = <String, RegisteredOriginal>{
                for (final b in owner.library.visibleBooks)
                  for (final o in originalsFor(owner.library, bookId: b.id))
                    o.id: o,
                for (final record in owner.library.records.where(
                  (r) => r.bookId == null,
                ))
                  for (final o in originalsFor(
                    owner.library,
                    recordId: record.id,
                  ))
                    o.id: o,
              }.values.toList();
              final picker = paperPanelRoute<RegisteredOriginal>(
                (ctx) => SourceReading(
                  originals: originals,
                  initiallyUnwritten: true,
                  startedIds: startedOriginalIds(owner.library.pages),
                  style: owner.library.style,
                  transcribeLabel: '필사하기',
                  onTranscribe: (original) => Navigator.pop(ctx, original),
                ),
                color: originalPanelColor,
              );
              final picked = await route.navigator!.push(picker);
              await picker.completed;
              if (picked == null || !roomCurrent()) return;
              await startWriting(
                seat,
                destination,
                CafeSentence(
                  picked.id,
                  '담은 원문',
                  picked.text,
                  sourceCitation: picked.citation,
                ),
                null,
                false,
                picked,
              );
            },
            onChooseDeskBook: (deskContext) async {
              final source = await showSourceSearch(
                deskContext,
                owner.library.style,
                _intake,
                stayInApp: true,
                catalogSelectionLabel: '책상에 펼치기',
                shelfLibrary: owner,
              );
              final text = source?.text?.trim();
              return !roomCurrent() || text == null || text.isEmpty
                  ? null
                  : CafeSentence(
                      'desk-source',
                      '원문',
                      text,
                      sourceCitation: source?.citation ?? '',
                    );
            },
          ),
        ),
      );
      if (!mounted) return;
      await Navigator.of(context).push(route);
      await route.completed;
      if (sameOwner() && deskPageId != null) {
        setState(() => _cafeFocus = null);
      }
    } catch (_) {
      if (current()) _sourceNotice('필사 카페를 열지 못했어요. 다시 눌러 주세요.');
    } finally {
      _openingCafeDesk = false;
    }
  }

  Future<bool> _turnCafePage(PageRoute<void> route, bool forward) async {
    if (route.isCurrent != true || _cafeFocus == null) return false;
    final owner = c, origin = page.id;
    final pages = _volumePages;
    final index = pages.indexWhere((item) => item.id == origin);
    final target = index + (forward ? 1 : -1);
    if (index < 0 || target < 0) return false;
    if (target < pages.length) {
      await _openPage(pages[target].id, inCafe: true);
    } else {
      await _appendPage(inCafe: true);
    }
    return mounted && c == owner && page.id != origin;
  }

  Future<void> _showCafeNotebook(
    LibraryController owner,
    NavigatorState navigator,
    CafeDeskPen pen,
  ) async {
    late final PageRoute<void> route;
    bool closing = false;
    Future<void> close() async {
      if (closing ||
          !route.isCurrent ||
          c != owner ||
          _accountLocked ||
          _pageNavigationBusy ||
          !_canLeaveInput()) {
        return;
      }
      closing = true;
      try {
        _blur();
        await owner.settled;
        if (mounted &&
            c == owner &&
            route.isCurrent &&
            !_accountLocked &&
            !_pageNavigationBusy &&
            !_editorComposing &&
            !owner.composing &&
            owner.saveError == null) {
          navigator.pop();
        }
      } finally {
        closing = false;
      }
    }

    route = cafeDeskRoute<void>(
      (_) => AnimatedBuilder(
        animation: Listenable.merge([owner, _cafeNotebookUpdates]),
        builder: (context, _) {
          PaperNavigationScope.maybeOf(context)?.name(context, '필사 노트');
          PaperNavigationScope.maybeOf(
            context,
          )?.markCafeReturnDestination(context);
          final current = page, pages = _volumePages;
          final index = math.max(
            0,
            pages.indexWhere((item) => item.id == current.id),
          );
          final blocked =
              _editorComposing ||
              owner.composing ||
              owner.saveError != null ||
              _pageNavigationBusy ||
              _accountLocked;
          final previous = index > 0 ? pages[index - 1] : null;
          final atEnd = index == pages.length - 1;
          final next = atEnd
              ? WritingPage(
                  id: 'preview-next:${current.id}',
                  recordId: current.recordId,
                  number: current.number + 1,
                )
              : pages[index + 1];
          final style = _paperStyle(book);
          final canSwipe =
              !blocked &&
              !editorFocus.hasFocus &&
              _toolFor(style) == PaperTool.writing;
          final compact = MediaQuery.sizeOf(context).height < 520;
          void turn(bool forward) => _cafePageTurn.turnPage(forward);
          bool directTurn(WritingPage target, {WritingPage? from}) =>
              target.text.trim().isNotEmpty &&
              _needsDirectTurn(target, from: from);
          Widget neighbour(WritingPage target, int position) => _paperSurface(
            target,
            position,
            pages.length + (position >= pages.length ? 1 : 0),
            compact,
            preview: true,
            cafePreview: true,
            navigationEnabled: false,
            surfaceContext: context,
          );
          return PopScope<void>(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) unawaited(close());
            },
            child: _paperSurface(
              current,
              index,
              pages.length,
              compact,
              preview: false,
              navigationEnabled: !blocked,
              surfaceContext: context,
              cafeBack: close,
              onChooseCafeNotebook: () => _chooseWritingNotebook(owner, route),
              onCafePrevious: !blocked && previous != null
                  ? () => turn(false)
                  : null,
              onCafeNext: !blocked ? () => turn(true) : null,
              deskPen: pen,
              turnPaper: (paper, outline) => PaperSwipe(
                key: const ValueKey('cafe-paper-swipe'),
                touchOnly: true,
                onPrevious: canSwipe && previous != null
                    ? () => turn(false)
                    : null,
                onNext: canSwipe ? () => turn(true) : null,
                onTurnOrigin: (origin) => _cafePageTurn.start(origin: origin),
                onTurnUpdate: _cafePageTurn.update,
                onTurnEnd: _cafePageTurn.end,
                onTurnCancel: _cafePageTurn.cancel,
                child: PageTurnView(
                  key: ValueKey((owner, owner.editorEpoch)),
                  controller: _cafePageTurn,
                  directPageChange: _directPageChange,
                  page: current,
                  style: style,
                  scopeId: book?.id ?? current.recordId,
                  position: index,
                  editing: owner.editorFocused,
                  composing: _editorComposing || owner.composing,
                  onTurn: (forward) => _turnCafePage(route, forward),
                  previous: previous == null
                      ? null
                      : neighbour(previous, index - 1),
                  next: neighbour(next, index + 1),
                  previousDirect:
                      previous != null && directTurn(previous, from: current),
                  nextDirect: directTurn(next, from: current),
                  directIncoming: directTurn(current),
                  paperOutline: outline,
                  child: paper,
                ),
              ),
            ),
          );
        },
      ),
      approachingNotebook: true,
    );
    setState(() => _cafeNotebookRoute = route);
    _cafeNotebookUpdates.value++;
    try {
      unawaited(navigator.push(route));
      await route.completed;
    } finally {
      if (mounted) {
        editorFocus.unfocus();
        setState(() => _cafeNotebookRoute = null);
        _cafeNotebookUpdates.value++;
      }
    }
  }

  Future<void> _chooseWritingNotebook(
    LibraryController owner,
    PageRoute<void> route,
  ) async {
    final session = _cafeFocus;
    final origin = page.id;
    bool current() =>
        mounted &&
        route.isCurrent &&
        c == owner &&
        !_accountLocked &&
        page.id == origin;
    if (session == null ||
        !current() ||
        _pageNavigationBusy ||
        !_canLeaveInput()) {
      return;
    }
    final previous = book?.id;
    _blur();
    await owner.settled;
    if (!current() || owner.saveError != null) return;
    final bookId = await chooseCafeNotebook(
      route.subtreeContext!,
      books: owner.library.visibleBooks,
      selectedId: previous,
      coverIndexFor: owner.coverIndexFor,
      library: owner,
    );
    if (!current() ||
        bookId == null ||
        !owner.library.visibleBooks.any((book) => book.id == bookId)) {
      return;
    }
    try {
      final space = await session.room.load();
      if (!current()) return;
      if (!space.hasNotebookChoice || space.selectedBookId != bookId) {
        await session.room.save(space.withNotebook(bookId));
      }
      if (!current() || bookId == previous) return;
      final now = DateTime.now();
      final source = _guidedDraft?.page.id == origin
          ? _guidedDraft?.original
          : page.passages.map(passageOriginal).nonNulls.firstOrNull;
      await _prepareCafeWriting(
        owner,
        session.room,
        session.seat,
        _cafeNotebookPage(owner, bookId),
        bookId,
        CafeSentence(
          _todayTranscription.original.id,
          '오늘의 필사',
          _todayTranscription.original.text,
          sourceCitation: _todayTranscription.original.citation,
        ),
        now,
        source: source,
      );
    } catch (_) {
      if (current()) _sourceNotice('노트를 펼치지 못했어요. 다시 눌러 주세요.');
    }
  }

  Future<String?> _prepareCafeWriting(
    LibraryController owner,
    CafeSpaceStore room,
    CafeSeat seat,
    WritingPage? existing,
    String? selectedBookId,
    CafeSentence sentence,
    DateTime now, {
    RegisteredOriginal? source,
    bool preserveSourceId = false,
  }) async {
    if (existing != null) {
      final target = existing.id;
      await _openPage(target, paperTurn: false);
      if (!mounted ||
          c != owner ||
          _accountLocked ||
          owner.saveError != null ||
          page.id != target) {
        return null;
      }
      setState(() {
        _paperTool = PaperTool.writing;
        _cafeFocus = (recordId: existing.recordId, room: room, seat: seat);
      });
      return target;
    }
    final sharedDaily =
        source == null && DailyTranscription.isOriginalId(sentence.id);
    final daily =
        source == null &&
        (CafeEditorial.isDailyRecord(sentence.id) || sharedDaily);
    final next = _dailyCafeDraft(
      owner.library,
      daily ? sentence.id : '$_deskRecordPrefix${const Uuid().v4()}',
    );
    final original = RegisteredOriginal(
      preserveSourceId
          ? source!.id
          : sharedDaily
          ? sentence.id
          : '${next.recordId}-source',
      source?.text ?? sentence.text,
      citation: source?.citation ?? sentence.citation,
      writingRange: source?.writingRange,
      photoId: source?.photoId,
      photoGuide: source?.photoGuide ?? false,
      photoRegion: source?.photoRegion,
      photoLines: source?.photoLines ?? const [],
      exerciseParts: source?.exerciseParts ?? const [],
      isFullPage: source?.isFullPage ?? false,
      registeredAt: now.millisecondsSinceEpoch,
    );
    await _navigatePage(() async {
      if (selectedBookId != null &&
          !owner.library.visibleBooks.any(
            (book) => book.id == selectedBookId,
          )) {
        return;
      }
      setState(() {
        _prepareGuidedDraft(next, original, bookId: selectedBookId);
        _cafeFocus = (recordId: next.recordId, room: room, seat: seat);
      });
    }, paperTurn: false);
    return mounted &&
            c == owner &&
            !_accountLocked &&
            owner.saveError == null &&
            page.id == next.id
        ? next.id
        : null;
  }

  Future<void> _startCafeFreePage(String originId) async {
    final owner = c;
    final origin = page;
    final route = _cafeNotebookRoute;
    if (route?.isCurrent != true ||
        origin.id != originId ||
        fresh ||
        _pageNavigationBusy ||
        owner.saveError != null ||
        !_canLeaveInput()) {
      return;
    }
    await _navigatePage(() async {
      final next = owner.library.pages
          .where(
            (p) =>
                p.recordId == origin.recordId &&
                p.number > origin.number &&
                p.passages.isEmpty &&
                p.guidedOriginalId == null,
          )
          .firstOrNull;
      if (next == null) {
        owner.addPage(recordId: origin.recordId);
      } else {
        owner.openPage(next.id);
      }
      _bookLeaf = null;
      _paperTool = PaperTool.writing;
      _guidedDraft = null;
    }, paperTurn: false);
    if (mounted &&
        c == owner &&
        route?.isCurrent == true &&
        owner.saveError == null &&
        page.id != originId) {
      _focusTranscription(owner, page.id);
    }
  }

  Future<void> _openCafeTools(LibraryController owner, String? bookId) async {
    if (!mounted || c != owner || _accountLocked) return;
    final target = owner.library.visibleBooks
        .where((book) => book.id == bookId)
        .firstOrNull;
    await Navigator.of(context).push<void>(
      paperSheetRoute(
        (_) => ToolsScreen(
          controller: owner,
          bookId: target?.id,
          paperTool: _toolFor(_paperStyle(target)),
          onToolSelected: (tool) {
            if (mounted && c == owner && !_accountLocked) {
              setState(() => _paperTool = tool);
            }
          },
        ),
      ),
    );
  }

  Future<void> _findDeskOriginal(BuildContext deskContext) async {
    final session = _cafeFocus;
    final owner = c;
    final origin = page.id;
    final notebookId = book?.id;
    final notebookRoute = _cafeNotebookRoute;
    bool notebookCurrent() =>
        mounted &&
        deskContext.mounted &&
        c == owner &&
        !_accountLocked &&
        page.id == origin &&
        notebookRoute != null &&
        identical(notebookRoute, _cafeNotebookRoute) &&
        notebookRoute.isCurrent;
    if (session == null ||
        !notebookCurrent() ||
        _readingSource ||
        _sourceBusy ||
        _pageNavigationBusy ||
        !_canLeaveInput()) {
      return;
    }
    _readingSource = true;
    _blur();
    try {
      await owner.settled;
      if (!deskContext.mounted || !notebookCurrent()) return;
      if (owner.saveError != null) {
        _sourceNotice('글을 저장하지 못했어요. ‘다시 저장’을 눌러 주세요.');
        return;
      }
      final source = await showSourceSearch(
        deskContext,
        _paperStyle(book),
        _intake,
        stayInApp: true,
        catalogSelectionLabel: '책상에 펼치기',
        shelfLibrary: owner,
      );
      final text = source?.text?.trim();
      if (text == null || text.isEmpty || !notebookCurrent()) {
        return;
      }
      await _navigatePage(() async {
        if (!notebookCurrent()) return;
        final id = '$_deskRecordPrefix${const Uuid().v4()}';
        final next = WritingPage(id: '$id-page', recordId: id, number: 1);
        final original = RegisteredOriginal(
          '$id-source',
          text,
          citation: source?.citation ?? '',
          registeredAt: DateTime.now().millisecondsSinceEpoch,
        );
        setState(() {
          _bookLeaf = null;
          _paperTool = PaperTool.writing;
          draftBookId = notebookId;
          draft = next;
          fresh = true;
          userFresh = true;
          _guidedDraft = (
            page: owner.attachedPage(next, original),
            original: original,
          );
          _cafeFocus = (recordId: id, room: session.room, seat: session.seat);
        });
      }, paperTurn: false);
    } finally {
      _readingSource = false;
    }
  }

  void _settings() {
    if (_activePanel?.isCurrent != true || _accountLocked) return;
    Navigator.of(context).push(
      paperPanelRoute<void>(
        (_) => LibrarySettings(
          controller: c,
          onArchive: _archive,
          appManagement: _appManagement,
          beforeAppUpdate: _canReturnToWriting,
          onSync: widget.sync?.available == true ? _syncInfo : null,
        ),
      ),
    );
  }

  void _chooseWritingBook() {
    if (c.library.visibleBooks.isNotEmpty) {
      _collection();
    } else {
      _createBook();
    }
  }

  Future<void> _createBook() async {
    if (_accountLocked || !_canLeaveInput()) return;
    final owner = c;
    _blur();
    final values = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const NewBookDialog(),
    );
    if (values == null || !mounted || c != owner || _accountLocked) return;
    await owner.settled;
    if (!mounted || c != owner || _accountLocked || owner.saveError != null) {
      return;
    }
    setState(() {
      _bookLeaf = null;
      fresh = false;
      userFresh = false;
    });
    owner.createBook(values.$1, values.$2);
    await _finishWritingNavigation();
  }

  void _menu({bool fromCafe = false}) {
    if (_pageNavigationBusy ||
        _accountLocked ||
        _activePanel?.isCurrent == true) {
      return;
    }
    if (_editorComposing || c.composing) {
      setState(() => _showToolsInputNotice = true);
      return;
    }
    _blur();
    if (fromCafe) {
      unawaited(_openCafeTools(c, book?.id));
      return;
    }
    _openPanel(
      ToolsScreen(
        controller: c,
        bookId: book?.id,
        paperTool: _toolFor(_paperStyle(book)),
        onToolSelected: (tool) {
          if (_activePanel?.isCurrent != true || _accountLocked) return;
          setState(() => _paperTool = tool);
        },
      ),
      sheet: true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDaily();
      _pollSources();
      unawaited(_appManagement.refreshOnResume());
    } else {
      _pageAudio?.pause();
    }
  }

  String _sharedRecordId(IncomingSource share) => 'shared-source-${share.id}';

  bool _isShareRegistered(IncomingSource share) {
    final id = _sharedRecordId(share);
    return c.library.records.any((record) => record.id == id) ||
        c.library.originalRemovals.any((entry) => entry.originalId == id) ||
        c.library.visibleBooks.any(
          (book) => book.originals.any((original) => original.id == id),
        );
  }

  Future<void> _pollSources({bool openAutomatically = true}) async {
    if (!mounted || _accountLocked) return;
    if (_pollingSources) {
      _pollAgain = true;
      return;
    }
    _pollingSources = true;
    try {
      if (!_checkedPhotoRecovery) {
        _checkedPhotoRecovery = true;
        try {
          final photo = await _intake.recoverPhoto();
          if (mounted && photo != null) setState(() => _recoveredPhoto = photo);
        } on SourceIntakeException catch (error) {
          if (mounted) _sourceNotice(error.message);
        }
      }
      final shares = await _intake.pendingShares();
      if (!mounted || _accountLocked) return;
      IncomingSource? pending;
      for (final share in shares) {
        final imported = _isShareRegistered(share);
        if (imported && !c.saving && c.saveError == null) {
          // A crash after a successful save and before acknowledgement must
          // not import the same OS delivery twice.
          await _intake.acknowledgeShare(share.id);
          if (!mounted || _accountLocked) return;
        } else {
          pending ??= share;
        }
      }
      if (_incoming?.id != pending?.id) setState(() => _incoming = pending);
      if (openAutomatically &&
          !_sourceBusy &&
          !_pageNavigationBusy &&
          !editorFocus.hasFocus &&
          !_editorComposing &&
          !c.composing &&
          c.saveError == null &&
          ModalRoute.of(context)?.isCurrent == true &&
          (_recoveredPhoto != null ||
              (pending != null && !_shownShares.contains(pending.id)))) {
        unawaited(_openPendingSource());
      }
    } catch (_) {
      if (mounted && !_accountLocked) {
        _sourceNotice('가져온 원문을 열지 못했어요. 다시 시도해 주세요.');
      }
    } finally {
      _pollingSources = false;
      if (_pollAgain && mounted) {
        _pollAgain = false;
        unawaited(_pollSources());
      }
    }
  }

  void _sourceNotice(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openPendingSource() async {
    if (_sourceBusy ||
        _accountLocked ||
        !_canLeaveInput() ||
        c.saveError != null) {
      return;
    }
    if (_recoveredPhoto case final photo?) {
      setState(() => _recoveredPhoto = null);
      await _source(initialPhoto: photo);
    } else if (_incoming case final share?) {
      _shownShares.add(share.id);
      await _source(shared: share);
    }
  }

  Future<void> _discardPendingSource() async {
    if (_recoveredPhoto != null) {
      setState(() => _recoveredPhoto = null);
      return;
    }
    final share = _incoming;
    if (share == null) return;
    try {
      await _intake.acknowledgeShare(share.id);
      if (mounted) await _pollSources();
    } catch (_) {
      if (mounted) _sourceNotice('받은 원문을 지우지 못했어요. 다시 시도해 주세요.');
    }
  }

  void _retrySave() {
    c.retrySave();
    c.settled.then((_) {
      if (mounted && c.saveError == null && _incoming != null) _pollSources();
    });
  }

  Future<SourceImportResult?> _reviewOriginal({
    IncomingSource? shared,
    SourcePhoto? initialPhoto,
    RegisteredOriginal? extractFrom,
    Future<bool> Function(SourceImportResult)? onSaveExtraction,
    Future<bool> Function(SourceImportResult)? onSaveOriginal,
    Future<bool> Function(SourceImportResult)? onSaveTranscription,
    Future<bool> Function(NotebookPhotoImportResult)? onSaveNotebook,
    String? bookId,
    bool allowUnbound = true,
  }) async {
    final books = {
      for (final book in c.library.visibleBooks) book.id: book.title,
    };
    final targetBook = c.library.visibleBooks
        .where((item) => item.id == bookId)
        .firstOrNull;
    final style = _paperStyle(targetBook);
    final sharedText = shared?.text.trim() ?? '';
    final linkOnly = RegisteredOriginal.webLink(sharedText) != null;
    final photo = shared?.hasPhoto == true
        ? await _intake.readSharedPhoto(shared!.id)
        : initialPhoto;
    if (!mounted) return null;
    final recommendations =
        shared == null && extractFrom == null && photo == null
        ? recommendedOriginalWorks(c.library, today: DateTime.now())
        : const <SourceRecommendation>[];
    final route = MaterialPageRoute<SourceImportResult>(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: originalPanelColor,
        body: Center(
          child: SizedBox(
            width: writingSurfaceMaxWidth,
            child: SourceImportSheet(
              intake: _intake,
              initialText: linkOnly ? '' : sharedText,
              initialCitation:
                  extractFrom?.citation ?? (linkOnly ? sharedText : ''),
              initialPhoto: photo,
              existingPhotoId: extractFrom?.photoId,
              onSaveExtraction: onSaveExtraction,
              onSaveOriginal: onSaveOriginal,
              onSaveTranscription: onSaveTranscription,
              onSaveNotebook: onSaveNotebook,
              initialPhotoRegion: extractFrom?.photoRegion,
              style: style,
              shared: shared != null,
              registration: shared == null && extractFrom == null,
              books: books,
              bookId: bookId,
              allowUnbound: allowUnbound,
              recommendations: recommendations,
              shelfLibrary: c,
            ),
          ),
        ),
      ),
    );
    final result = await Navigator.of(context).push(route);
    await route.completed;
    return result;
  }

  Future<bool?> _saveShelfPassage(
    LibraryController owner,
    String? preferredBookId,
    String text,
    String citation,
  ) async {
    bool canSave() =>
        mounted &&
        c == owner &&
        !_accountLocked &&
        !owner.composing &&
        !owner.editorFocused;
    await owner.settled;
    if (!canSave()) return false;
    final library = owner.library;
    final book =
        library.visibleBooks
            .where((book) => book.id == preferredBookId)
            .firstOrNull ??
        library.activeBook ??
        library.visibleBooks.firstOrNull;
    final page = library.activePage;
    (String, String)? newBook;
    if (book == null && library.activeRecord == null) {
      if (!mounted) return false;
      newBook = await showDialog<(String, String)>(
        context: context,
        builder: (_) => const NewBookDialog(submitLabel: '책 만들고 담기'),
      );
      if (newBook == null) return null;
      if (!canSave()) return false;
    }
    final saved = await owner.saveNewOriginal(
      bookId: book?.id,
      page: book == null && newBook == null ? page : null,
      newBook: newBook,
      original: RegisteredOriginal(
        const Uuid().v4(),
        text,
        citation: citation,
        registeredAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    return saved != null;
  }

  Future<_SavedOriginal?> _registerOriginal({
    String? bookId,
    WritingPage? selectedPage,
    SourcePhoto? initialPhoto,
  }) async {
    if (_sourceBusy || _accountLocked || !_canLeaveInput()) return null;
    final owner = c;
    _sourceBusy = true;
    try {
      await owner.settled;
      if (!mounted || c != owner || _accountLocked || owner.saveError != null) {
        return null;
      }
      RegisteredOriginal? registered;
      String? transcriptionPageId, notebookPageId, notebookBookId;
      final origin = page;
      final originalId = const Uuid().v4();
      final registeredAt = DateTime.now().millisecondsSinceEpoch;
      bool canSave() =>
          mounted &&
          c == owner &&
          !_accountLocked &&
          !owner.composing &&
          page.id == origin.id;
      RegisteredOriginal originalFor(SourceImportResult result) =>
          RegisteredOriginal(
            originalId,
            result.text,
            citation: result.citation,
            registeredAt: registeredAt,
            photoId: result.photoId,
            photoRegion: result.photoRegion,
            photoGuide: result.photoGuide,
            isFullPage: result.isFullPage,
            photoLines: result.photoLines,
            exerciseParts: result.exerciseParts,
          );

      final result = await _reviewOriginal(
        initialPhoto: initialPhoto,
        bookId: bookId,
        allowUnbound: selectedPage != null,
        onSaveOriginal: (result) async {
          if (!canSave()) return false;
          registered = await owner.saveNewOriginal(
            bookId: result.bookId,
            page: selectedPage,
            original: originalFor(result),
          );
          return registered != null;
        },
        onSaveNotebook: (result) async {
          if (!canSave()) return false;
          final next = fresh ? draft : _blank();
          final saved = await owner.saveImportedNotebook(
            draft: next,
            bookId: result.bookId,
            text: result.text,
            photo: result.photo,
          );
          if (!saved || !mounted || c != owner || _accountLocked) return false;
          notebookPageId = next.id;
          notebookBookId = result.bookId;
          _showImportedTranscription();
          return true;
        },
        onSaveTranscription: (result) async {
          if (!canSave()) return false;
          final original = originalFor(result);
          final next = fresh ? draft : _blank();
          final saved = await owner.saveImportedTranscription(
            draft: next,
            bookId: result.bookId,
            looseRecordId: origin.recordId,
            original: original,
          );
          if (!saved || !mounted || c != owner || _accountLocked) return false;
          _showImportedTranscription();
          registered = original;
          transcriptionPageId = next.id;
          return true;
        },
      );
      if (notebookPageId != null && mounted && c == owner && !_accountLocked) {
        return (
          bookId: notebookBookId,
          original: null,
          startWriting: true,
          transcriptionPageId: notebookPageId,
        );
      }
      if (result == null ||
          registered == null ||
          !mounted ||
          c != owner ||
          _accountLocked) {
        return null;
      }
      if (result.bookId == null && selectedPage != null && fresh) {
        fresh = false;
        userFresh = false;
      }
      return (
        bookId: result.bookId,
        original: registered!,
        startWriting: result.startWriting,
        transcriptionPageId: transcriptionPageId,
      );
    } finally {
      _sourceBusy = false;
    }
  }

  Future<void> _source({
    IncomingSource? shared,
    SourcePhoto? initialPhoto,
  }) async {
    if (_sourceBusy ||
        _pageNavigationBusy ||
        _accountLocked ||
        !_canLeaveInput()) {
      return;
    }
    final owner = c, selectedPage = page;
    _blur();
    if (shared == null) {
      final saved = await _registerOriginal(
        bookId: book?.id,
        selectedPage: selectedPage,
        initialPhoto: initialPhoto,
      );
      if (saved != null) await _afterOriginalSave(selectedPage, saved);
      return;
    }
    _sourceBusy = true;
    try {
      await owner.settled;
      if (!mounted ||
          c != owner ||
          _accountLocked ||
          owner.saveError != null ||
          page.id != selectedPage.id ||
          owner.composing ||
          editorFocus.hasFocus) {
        return;
      }
      final id = _sharedRecordId(shared);
      if (_isShareRegistered(shared)) {
        await _pollSources();
        return;
      }
      final SourceImportResult? result;
      RegisteredOriginal? registered;
      String? transcriptionPageId;
      bool notebookImported = false;
      final registeredAt = DateTime.now().millisecondsSinceEpoch;
      final sharedPage = WritingPage(id: '$id-page', recordId: id, number: 1);
      bool canSave() =>
          mounted &&
          c == owner &&
          !_accountLocked &&
          !owner.composing &&
          page.id == selectedPage.id &&
          !_isShareRegistered(shared);
      RegisteredOriginal originalFor(SourceImportResult result) =>
          RegisteredOriginal(
            id,
            result.text,
            citation: result.citation,
            registeredAt: registeredAt,
            photoId: result.photoId,
            photoRegion: result.photoRegion,
            photoGuide: result.photoGuide,
            isFullPage: result.isFullPage,
            photoLines: result.photoLines,
            exerciseParts: result.exerciseParts,
          );
      try {
        result = await _reviewOriginal(
          shared: shared,
          bookId: book?.id,
          onSaveOriginal: (result) async {
            if (!canSave()) return false;
            registered = await owner.saveNewOriginal(
              bookId: result.bookId,
              page: result.bookId == null ? sharedPage : selectedPage,
              original: originalFor(result),
            );
            return registered != null;
          },
          onSaveNotebook: (result) async {
            if (!canSave()) return false;
            final saved = await owner.saveImportedNotebook(
              draft: sharedPage,
              bookId: result.bookId,
              text: result.text,
              photo: result.photo,
            );
            if (!saved || !mounted || c != owner || _accountLocked) {
              return false;
            }
            notebookImported = true;
            _showImportedTranscription();
            return true;
          },
          onSaveTranscription: (result) async {
            if (!canSave()) return false;
            final original = originalFor(result);
            final saved = await owner.saveImportedTranscription(
              draft: sharedPage,
              bookId: result.bookId,
              looseRecordId: selectedPage.recordId,
              original: original,
            );
            if (!saved || !mounted || c != owner || _accountLocked) {
              return false;
            }
            _showImportedTranscription();
            registered = original;
            transcriptionPageId = sharedPage.id;
            return true;
          },
        );
      } on SourceIntakeException catch (error) {
        if (mounted) _sourceNotice(error.message);
        return;
      }
      if (notebookImported && mounted && c == owner && !_accountLocked) {
        await _pollSources(openAutomatically: false);
        return;
      }
      if (result == null ||
          registered == null ||
          !mounted ||
          c != owner ||
          _accountLocked) {
        return;
      }
      if (result.bookId == null) {
        fresh = false;
        userFresh = false;
      }
      await _pollSources(openAutomatically: false);
      if (!mounted || c != owner || _accountLocked) return;
      _sourceBusy = false;
      await _afterOriginalSave(page, (
        bookId: result.bookId,
        original: registered!,
        startWriting: result.startWriting,
        transcriptionPageId: transcriptionPageId,
      ));
    } finally {
      _sourceBusy = false;
    }
  }

  Future<RegisteredOriginal?> _extractArchivedPhoto(
    LibraryController owner,
    String? bookId,
    String recordId,
    RegisteredOriginal original,
  ) async {
    final photoId = original.photoId;
    if (_sourceBusy ||
        _accountLocked ||
        original.canTranscribe ||
        photoId == null) {
      return null;
    }
    _sourceBusy = true;
    try {
      final bytes = await const OriginalPhotoStore().load(photoId);
      if (!mounted || c != owner || _accountLocked || owner.saveError != null) {
        return null;
      }
      if (bytes == null) {
        _sourceNotice('이 기기에 보관된 사진이 없어요.');
        return null;
      }
      RegisteredOriginal? saved;
      await _reviewOriginal(
        initialPhoto: SourcePhoto(photoId, bytes),
        bookId: bookId,
        extractFrom: original,
        onSaveExtraction: (result) async {
          if (!mounted || c != owner || _accountLocked) return false;
          saved = await owner.saveOriginalEdit(
            bookId: bookId,
            recordId: recordId,
            original: original,
            text: result.text,
            citation: result.citation,
            extraction: (
              isFullPage: result.isFullPage,
              photoLines: result.photoLines,
              exerciseParts: result.exerciseParts,
              photoRegion: result.photoRegion,
            ),
          );
          return saved != null;
        },
      );
      return saved;
    } catch (_) {
      if (mounted) _sourceNotice('사진에서 원문을 가져오지 못했어요.');
      return null;
    } finally {
      _sourceBusy = false;
    }
  }

  void _showImportedTranscription() => setState(() {
    _bookLeaf = null;
    fresh = false;
    userFresh = false;
    _directPageChange++;
  });

  Future<void> _afterOriginalSave(
    WritingPage origin,
    _SavedOriginal saved,
  ) async {
    final original = saved.original;
    if (original == null) return;
    if (saved.transcriptionPageId case final target?) {
      _focusTranscription(c, target);
      return;
    }
    if (page.id != origin.id) return;
    if (saved.startWriting) {
      await _startTranscription(original, saved.bookId, origin);
      return;
    }
    final destination = c.library.visibleBooks
        .where((item) => item.id == saved.bookId)
        .firstOrNull;
    await _showOriginals(
      originalBook: destination,
      revealOriginalId: original.id,
      unbound: saved.bookId == null,
    );
  }

  String _transcribeLabel(String? bookId, WritingPage page) => '필사하기';

  Future<void> _startTranscription(
    RegisteredOriginal original,
    String? bookId,
    WritingPage origin,
  ) async {
    if (page.id != origin.id) return;
    String? target;
    final owner = c;
    await _navigatePage(() async {
      if (bookId != null &&
          !c.library.visibleBooks.any((item) => item.id == bookId)) {
        return;
      }
      if (bookId == null &&
          !c.library.records.any((item) => item.id == origin.recordId)) {
        return;
      }
      final originals = originalsFor(
        owner.library,
        bookId: bookId,
        recordId: origin.recordId,
      );
      final source =
          originals.where((item) => item.id == original.id).firstOrNull ??
          originals
              .where(
                (item) =>
                    item.text == original.text &&
                    item.citation == original.citation &&
                    item.photoId == original.photoId &&
                    listEquals(item.photoRegion, original.photoRegion),
              )
              .firstOrNull;
      if (source == null) return;
      // Each new transcription is its own writing; continuation uses addPage.
      final next = fresh ? draft : _blank();
      _bookLeaf = null;
      fresh = false;
      userFresh = false;
      c.saveDraft(
        c.attachedPage(
          next,
          original.photoGuide
              ? original
              : source.withDetails(
                  reflection: source.reflection,
                  writingRange: source.writingRange,
                  photoGuide: false,
                ),
        ),
        bookId: bookId,
        title: originalWritingTitle(source),
        // Loose originals belong to a record. Keep the catalog available when
        // starting another writing without a book.
        originals: bookId == null ? originals : const [],
        keepBlank: true,
        keepWithoutBook: true,
      );
      target = page.id;
    }, paperTurn: false);
    final opened = target;
    if (opened == null ||
        !mounted ||
        page.id != opened ||
        c != owner ||
        _accountLocked ||
        c.saveError != null) {
      return;
    }
    _focusTranscription(owner, opened);
  }

  void _focusTranscription(LibraryController owner, String target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && c == owner && !_accountLocked && page.id == target) {
        editorFocus.requestFocus();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _showOriginals({
    Book? bookDetails,
    Book? originalBook,
    String? revealOriginalId,
    bool unbound = false,
  }) async {
    if (_readingSource || _sourceBusy || _accountLocked || !_canLeaveInput()) {
      return;
    }
    final owner = c;
    final selectedPage = page;
    final selectedBook = unbound ? null : bookDetails ?? originalBook ?? book;
    final bookId = selectedBook?.id;
    _blur();
    _readingSource = true;
    final preferredOriginalId = bookDetails == null
        ? passageAt(selectedPage.passages, selectedPage.extent)?.original?.id ??
              selectedPage.guidedOriginalId
        : null;
    List<RegisteredOriginal> originals() => originalsFor(
      owner.library,
      bookId: bookId,
      recordId: selectedPage.recordId,
      preferredOriginalId: preferredOriginalId,
    );
    Map<String, ({Passage passage, bool marked})> writingLocations() {
      final sources = originals();
      final locations = originalWritingLocations(
        sources,
        owner.library.volumePages(
          bookId: bookId,
          recordId: selectedPage.recordId,
        ),
      );
      if (bookDetails == null) {
        for (final entry in originalWritingLocations(sources, [
          selectedPage,
        ]).entries) {
          locations[entry.key] = (
            passage: entry.value.passage,
            marked: entry.value.marked || locations[entry.key]?.marked == true,
          );
        }
      }
      return locations;
    }

    Future<_SavedOriginal?> register() => _registerOriginal(
      bookId: bookId,
      selectedPage: bookDetails == null ? selectedPage : null,
    );

    try {
      final available = originals();
      final activeLink = bookDetails == null
          ? passageAt(
              pageOriginals(selectedPage, available),
              selectedPage.extent,
            )
          : null;
      final guideMatch = matchTranscriptionPosition(
        selectedPage,
        activeLink,
        available,
      );
      final writingOriginalId =
          guideMatch != null &&
              activeLink != null &&
              !transcriptionCompleteAt(
                selectedPage,
                activeLink,
                owner.library.volumePages(recordId: selectedPage.recordId),
                available,
              )
          ? guideMatch.original.id
          : null;
      final match = bookDetails == null
          ? guideMatch ??
                matchOriginal(available, selectedPage.text, selectedPage.extent)
          : null;
      _SavedOriginal? savedAfterPanel;
      bool openedWriting = false;
      late final MaterialPageRoute<RegisteredOriginal> route;
      route = paperPanelRoute<RegisteredOriginal>(
        (_) => ListenableBuilder(
          listenable: owner,
          builder: (context, _) => SourceReading(
            originals: originals(),
            bookTitle: selectedBook?.title,
            transcribeLabel: _transcribeLabel(bookId, selectedPage),
            revealOriginalId: revealOriginalId,
            writingOriginalId: writingOriginalId,
            match: match,
            style: _paperStyle(selectedBook),
            onRegister: owner.saveError != null
                ? null
                : () async {
                    final saved = await register();
                    if (saved == null ||
                        !context.mounted ||
                        ModalRoute.of(context)?.isCurrent != true) {
                      return null;
                    }
                    if (saved.startWriting) {
                      savedAfterPanel = saved;
                      Navigator.of(context).pop();
                      return null;
                    }
                    if (saved.bookId != bookId) {
                      final title = owner.library.visibleBooks
                          .where((item) => item.id == saved.bookId)
                          .firstOrNull
                          ?.title;
                      _sourceNotice(
                        title == null ? '책 없이 담았어요.' : '‘$title’에 담았어요.',
                      );
                      return null;
                    }
                    return saved.original;
                  },
            writingLocations: writingLocations(),
            startedIds: startedOriginalIds(owner.library.pages),
            onExtractPhoto: owner.saveError == null
                ? (original) => _extractArchivedPhoto(
                    owner,
                    bookId,
                    selectedPage.recordId,
                    original,
                  )
                : null,
            onTranscribe: owner.saveError == null
                ? (original) {
                    if (!context.mounted ||
                        c != owner ||
                        _accountLocked ||
                        ModalRoute.of(context)?.isCurrent != true) {
                      return;
                    }
                    Navigator.of(context).pop(original);
                  }
                : null,
            onOpenWriting: (passage) =>
                _openPageFromPanel(route, owner, () async {
                  if (passage.page.id == selectedPage.id) {
                    await _openPage(selectedPage.id, paperTurn: false);
                  } else {
                    await _openPassage(passage, paperTurn: false);
                  }
                  openedWriting = true;
                }),
            onSetPosition:
                activeLink == null ||
                    activeLink.referenceOnly ||
                    guideMatch == null
                ? null
                : (original, offset) async {
                    if (!mounted ||
                        c != owner ||
                        _accountLocked ||
                        !route.isCurrent ||
                        !_canLeaveInput()) {
                      return false;
                    }
                    final saved = await owner.saveOriginalPosition(
                      pageId: selectedPage.id,
                      passageId: activeLink.id,
                      original: original,
                      offset: offset,
                    );
                    if (!saved ||
                        !mounted ||
                        c != owner ||
                        _accountLocked ||
                        !route.isCurrent) {
                      return false;
                    }
                    openedWriting = true;
                    route.navigator!.pop();
                    return true;
                  },
            onRetry: owner.saveError == null ? null : _retrySave,
            onEdit: (original, text, citation) async {
              if (!mounted || c != owner || _accountLocked) return null;
              return owner.saveOriginalEdit(
                bookId: bookId,
                recordId: selectedPage.recordId,
                original: original,
                text: text,
                citation: citation,
              );
            },
            onDelete: (original) async {
              if (!mounted || c != owner || _accountLocked) return false;
              return owner.deleteOriginal(
                bookId: bookId,
                recordId: selectedPage.recordId,
                original: original,
              );
            },
            onSaveReflection: (original, reflection) => _saveReflection(
              owner,
              bookId,
              selectedPage.recordId,
              original,
              reflection,
            ),
          ),
        ),
        color: originalPanelColor,
      );
      _sourceRoute = route;
      final action = await Navigator.of(context).push(route);
      await route.completed;
      if (_sourceRoute == route) _sourceRoute = null;
      if (savedAfterPanel case final saved?) {
        _readingSource = false;
        if (mounted && c == owner && !_accountLocked) {
          if (bookDetails != null && saved.startWriting) {
            await _afterSheet(() => _afterOriginalSave(selectedPage, saved));
          } else {
            await _afterOriginalSave(selectedPage, saved);
          }
        }
        return;
      }
      if (openedWriting && mounted && c == owner && !_accountLocked) {
        if (bookDetails != null) await _afterSheet(() async {});
        return;
      }
      if (action != null && mounted && c == owner && !_accountLocked) {
        if (bookDetails != null) {
          await _afterSheet(
            () => _startTranscription(action, bookId, selectedPage),
          );
        } else {
          await _startTranscription(action, bookId, selectedPage);
        }
        return;
      }
    } finally {
      _readingSource = false;
    }
  }

  Future<bool> _saveReflection(
    LibraryController owner,
    String? bookId,
    String recordId,
    RegisteredOriginal original,
    OriginalReflection? reflection,
  ) async {
    if (!mounted || c != owner || _accountLocked) return false;
    final latest = originalsFor(
      owner.library,
      bookId: bookId,
      recordId: recordId,
    ).where((item) => item.id == original.id).firstOrNull;
    if (latest == null ||
        latest.text != original.text ||
        latest.citation != original.citation) {
      return false;
    }
    return owner.saveOriginalReflection(
      bookId: bookId,
      recordId: recordId,
      original: latest,
      reflection: reflection,
    );
  }

  Future<void> _pages({bool bindDirectly = false}) async {
    if (_pageNavigationBusy ||
        !_canLeaveInput() ||
        (bindDirectly && c.saveError != null)) {
      return;
    }
    _blur();
    final owner = c;
    final fromCafe = _cafeNotebookRoute?.isCurrent == true;
    final selectedRecord = record;
    bool choosingBook = bindDirectly, binding = false, moveFailed = false;
    WritingPage? movingPage;
    late final PageRoute<void> route;
    late StateSetter updatePanel;

    void backToPageList() => updatePanel(() {
      choosingBook = false;
      movingPage = null;
      moveFailed = false;
    });

    Future<void> discardDraft(WritingPage target) async {
      if (!mounted || !fresh || draft.id != target.id || !_canLeaveInput()) {
        return;
      }
      await _openPageFromPanel(route, owner, () async {
        final currentBook = book;
        final previous = currentBook == null
            ? owner.library.activePage
            : owner.resumePageForBook(currentBook.id);
        if (previous != null) {
          await _openPage(previous.id, paperTurn: false);
        } else {
          setState(() {
            _prepareBlankDraft(currentBook?.id);
            if (currentBook != null && !fromCafe) {
              _bookLeaf = (
                bookId: currentBook.id,
                anchor: draft.id,
                leaf: _BookLeaf.frontCover,
              );
            }
            _directPageChange++;
          });
        }
        if (!mounted || c != owner || page.id == target.id) return;
        _guidedDraft = null;
        if (_cafeFocus case final session? when fromCafe) {
          setState(() {
            _cafeFocus = (
              recordId: page.recordId,
              room: session.room,
              seat: session.seat,
            );
          });
          _cafeNotebookUpdates.value++;
        }
      }, keepParent: fromCafe);
    }

    Future<void> chooseBook(String id) async {
      if (binding ||
          !mounted ||
          c != owner ||
          _accountLocked ||
          !route.isCurrent) {
        return;
      }
      final moving = movingPage;
      updatePanel(() {
        binding = true;
        moveFailed = false;
      });
      try {
        bool? pageMoved;
        if (id == 'new') {
          final values = await showDialog<(String, String)>(
            context: context,
            builder: (_) => NewBookDialog(
              submitLabel: moving != null
                  ? '책 만들고 옮기기'
                  : bindDirectly
                  ? '책 만들고 담기'
                  : '책 만들고 쓰기',
            ),
          );
          if (values == null ||
              !mounted ||
              c != owner ||
              _accountLocked ||
              !route.isCurrent) {
            return;
          }
          if (moving != null) {
            pageMoved = await owner.movePageToNewBook(
              moving,
              values.$1,
              values.$2,
            );
          } else if (selectedRecord != null) {
            owner.bindRecordToNewBook(selectedRecord.id, values.$1, values.$2);
          } else {
            final target = owner.addBook(values.$1, values.$2).id;
            setState(() => draftBookId = target);
          }
        } else if (moving != null) {
          pageMoved = await owner.movePageToBook(moving, id);
        } else if (selectedRecord != null) {
          owner.bindRecord(selectedRecord.id, id);
        } else {
          setState(() => draftBookId = id);
        }
        await owner.settled;
        if (!mounted || c != owner || _accountLocked || !route.isCurrent) {
          return;
        }
        if (pageMoved == false) {
          updatePanel(() => moveFailed = true);
          return;
        }
        if (pageMoved == true) {
          setState(() {
            fresh = false;
            userFresh = false;
            _bookLeaf = null;
            _firstPageView = null;
            _reveal = null;
            _directPageChange++;
            if (_cafeFocus case final session? when fromCafe) {
              _cafeFocus = (
                recordId: page.recordId,
                room: session.room,
                seat: session.seat,
              );
            }
          });
        }
        if (owner.saveError == null) {
          route.navigator!.pop();
          if (fromCafe) {
            _cafeNotebookUpdates.value++;
          } else {
            await _finishWritingNavigation();
          }
        }
      } finally {
        if (mounted && route.isActive) updatePanel(() => binding = false);
      }
    }

    route = paperSheetRoute<void>(
      (_) => StatefulBuilder(
        builder: (context, setPanelState) {
          updatePanel = setPanelState;
          return AnimatedBuilder(
            animation: owner,
            builder: (_, _) {
              final activeBook = book;
              final moving = movingPage;
              final destinationBooks = moving == null
                  ? owner.library.visibleBooks
                  : owner.library.recentlyModifiedBooks;
              final sourceBookId = moving == null
                  ? activeBook?.id
                  : owner.library.bookForRecord(moving.recordId)?.id;
              final pages = fresh && activeBook != null
                  ? [page, ...owner.library.volumePages(bookId: activeBook.id)]
                  : _volumePages;
              final style = _paperStyle(book);
              return PopScope(
                canPop:
                    (bindDirectly || !choosingBook) &&
                    !binding &&
                    owner.saveError == null,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop &&
                      choosingBook &&
                      !bindDirectly &&
                      !binding &&
                      owner.saveError == null) {
                    backToPageList();
                  }
                },
                child: PaperPanel(
                  color: panelPaperColor(paperColors[style.paperIndex]),
                  child: choosingBook
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              PaperPanelHeader(
                                movingPage != null
                                    ? '이 쪽을 옮길 책'
                                    : bindDirectly
                                    ? '내 책에 담기'
                                    : book == null
                                    ? '책에 넣기'
                                    : '다른 책으로 옮기기',
                                backLabel: bindDirectly ? '쓰던 쪽' : '쪽 목록',
                                allowWritingReturn: false,
                                canClose: !binding && owner.saveError == null,
                                onBack: bindDirectly ? null : backToPageList,
                              ),
                              Expanded(
                                child: ListView(
                                  children: [
                                    for (final target in destinationBooks.where(
                                      (b) => b.id != sourceBookId,
                                    ))
                                      ListTile(
                                        title: Text(target.title),
                                        leading: BookCover(
                                          title: '',
                                          width: 29,
                                          variant: owner.coverIndexFor(target),
                                          details: owner.detailsFor(target),
                                        ),
                                        enabled:
                                            !binding && owner.saveError == null,
                                        onTap: () => chooseBook(target.id),
                                      ),
                                    ListTile(
                                      title: const Text('새 책 만들기'),
                                      leading: const Icon(CupertinoIcons.plus),
                                      enabled:
                                          !binding && owner.saveError == null,
                                      onTap: () => chooseBook('new'),
                                    ),
                                  ],
                                ),
                              ),
                              if (moveFailed)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('쪽을 옮기지 못했어요. 다시 선택해 주세요.'),
                                ),
                              if (owner.saveError != null)
                                PaperSettingsSaveNotice(
                                  onRetry: () async {
                                    owner.retrySave();
                                    await owner.settled;
                                    if (mounted &&
                                        c == owner &&
                                        !_accountLocked &&
                                        owner.saveError == null &&
                                        route.isCurrent) {
                                      route.navigator!.pop();
                                    }
                                  },
                                ),
                            ],
                          ),
                        )
                      : PagesSheet(
                          pages: pages,
                          currentId: page.id,
                          style: style,
                          coverTitle: fromCafe ? null : activeBook?.title,
                          inCafe: fromCafe,
                          coverVariant: _coverVariant,
                          onChoose: (choice) =>
                              _openPageFromPanel(route, owner, () async {
                                if (choice.append) {
                                  await _appendPage(paperTurn: false);
                                } else if (choice.cover) {
                                  await _openCover(
                                    back: choice.backCover,
                                    paperTurn: false,
                                  );
                                } else if (choice.pageId case final id?) {
                                  await _openPage(id, paperTurn: false);
                                  final session = _cafeFocus;
                                  if (fromCafe &&
                                      session != null &&
                                      mounted &&
                                      c == owner &&
                                      !_accountLocked &&
                                      page.id == id) {
                                    setState(
                                      () => _cafeFocus = (
                                        recordId: page.recordId,
                                        room: session.room,
                                        seat: session.seat,
                                      ),
                                    );
                                    _cafeNotebookUpdates.value++;
                                  }
                                }
                              }, keepParent: fromCafe),
                          onReadAloud: readAloudEnabled
                              ? () {
                                  if (route.isCurrent != true ||
                                      c != owner ||
                                      _accountLocked ||
                                      !_canLeaveInput()) {
                                    return;
                                  }
                                  showReadAloud(
                                    context,
                                    library: owner.library,
                                    book: book,
                                    page: page,
                                    color: panelPaperColor(
                                      paperColors[style.paperIndex],
                                    ),
                                  );
                                }
                              : null,
                          onBind: fromCafe
                              ? null
                              : () {
                                  if (route.isCurrent &&
                                      c == owner &&
                                      !_accountLocked) {
                                    updatePanel(() => choosingBook = true);
                                  }
                                },
                          draftId: fresh ? draft.id : null,
                          canAppend: !fresh || activeBook != null,
                          onDiscardDraft: discardDraft,
                          onMove: (target) {
                            if (route.isCurrent &&
                                c == owner &&
                                !_accountLocked &&
                                owner.saveError == null &&
                                _canLeaveInput()) {
                              updatePanel(() {
                                movingPage = target;
                                choosingBook = true;
                              });
                            }
                          },
                          onTrash: (target) async {
                            if (!mounted ||
                                c != owner ||
                                _accountLocked ||
                                !_canLeaveInput()) {
                              return false;
                            }
                            final wasCurrent = page.id == target.id;
                            final bookId = book?.id;
                            final saved = await owner.trashPage(target);
                            if (saved &&
                                mounted &&
                                c == owner &&
                                !_accountLocked &&
                                wasCurrent) {
                              setState(() {
                                if (owner.library.activePage == null) {
                                  _prepareBlankDraft(bookId);
                                }
                                if (_cafeFocus case final session?
                                    when fromCafe) {
                                  _cafeFocus = (
                                    recordId: page.recordId,
                                    room: session.room,
                                    seat: session.seat,
                                  );
                                }
                                _directPageChange++;
                              });
                              if (route.isActive) updatePanel(() {});
                              if (fromCafe) _cafeNotebookUpdates.value++;
                            }
                            return saved;
                          },
                        ),
                ),
              );
            },
          );
        },
      ),
    );
    await Navigator.of(context).push(route);
  }

  @override
  Widget build(BuildContext context) {
    c.shelfViewportWidth =
        MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal;
    final locked =
        (widget.sync?.accountMismatch ?? false) ||
        (widget.sync?.signInRequired == true &&
            c.library.sync.accountId != null);
    if (locked) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(CupertinoIcons.lock, color: muted),
                const SizedBox(height: 20),
                Text(
                  widget.sync!.signInRequired
                      ? '로그인이 필요합니다.'
                      : '로그인 계정이 바뀌었습니다.',
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(height: 16),
                const Text(
                  '계정의 기록을 보호하고 있습니다.\n같은 계정으로 다시 연결해 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.8, color: muted),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: widget.sync!.signInRequired
                      ? widget.sync!.context.signIn
                      : widget.sync!.context.reload,
                  child: Text(
                    widget.sync!.signInRequired
                        ? 'ChatGPT로 로그인'
                        : '계정 책장 다시 불러오기',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final current = page;
    final pages = _volumePages;
    final index = pages.indexWhere((p) => p.id == current.id);
    final leaf = _visibleLeaf;
    final showingLeaf = leaf != null;
    final showingCover = showingLeaf && leaf != _BookLeaf.bookplate;
    final showingBack = leaf == _BookLeaf.backCover;
    final displayBook = _leafBook ?? book;
    final hasBook = displayBook != null;
    final hasBookplate =
        displayBook != null && c.detailsFor(displayBook).bookplate.enabled;
    final displayPages = displayBook?.id == book?.id && !fresh
        ? pages
        : (hasBook ? c.library.volumePages(bookId: displayBook.id) : pages);
    final navigationEnabled =
        !_pageNavigationBusy &&
        !_editorComposing &&
        !c.composing &&
        c.saveError == null;
    final canSwipe =
        navigationEnabled &&
        !editorFocus.hasFocus &&
        (showingLeaf || _toolFor(_paperStyle(book)) == PaperTool.writing);
    final compact = MediaQuery.sizeOf(context).height < 520;
    Widget paper(WritingPage target, int index, {bool preview = true}) =>
        _paperSurface(
          target,
          index,
          pages.length,
          compact,
          preview: preview,
          navigationEnabled: !preview && navigationEnabled,
        );
    Widget firstPaper() => _paperSurface(
      displayPages.firstOrNull ??
          const WritingPage(
            id: 'first-paper-preview',
            recordId: 'first-paper-preview',
            number: 1,
          ),
      0,
      math.max(displayPages.length, 1),
      compact,
      preview: true,
      navigationEnabled: false,
      previewBook: displayBook,
      previewFromTop: true,
    );
    Widget cover({bool back = false}) => BookFrontCover(
      title: displayBook!.title,
      author: displayBook.author,
      variant: c.coverIndexFor(displayBook),
      style: _paperStyle(displayBook),
      pageCount: displayPages.length,
      back: back,
      onOpen: () => _stepPage(back ? -1 : 1),
      onResume: !back && displayPages.isNotEmpty
          ? () => _resumeBook(displayBook)
          : null,
      onAppend: back ? _appendPage : null,
      onContents: back
          ? null
          : () => _collection(initialBookId: displayBook.id),
      onCollection: _collection,
    );
    Widget bookplate() => _insideBookplate(displayBook!, displayPages);
    final previous = switch (leaf) {
      _BookLeaf.frontCover => null,
      _BookLeaf.bookplate => cover(),
      _BookLeaf.backCover => paper(current, index),
      null =>
        index != 0
            ? paper(pages[index - 1], index - 1)
            : hasBookplate
            ? bookplate()
            : hasBook
            ? cover()
            : null,
    };
    final nextPage = index + 1 < pages.length
        ? pages[index + 1]
        : WritingPage(
            id: 'preview-next:${current.id}',
            recordId: current.recordId,
            number: current.number + 1,
          );
    return Scaffold(
      backgroundColor: appPaper,
      resizeToAvoidBottomInset: false,
      body: PageTurnView(
        key: ValueKey((c, c.editorEpoch)),
        controller: _pageTurn,
        directPageChange: _directPageChange,
        page: current,
        style: _paperStyle(book),
        scopeId: displayBook?.id ?? current.recordId,
        position: switch (leaf) {
          _BookLeaf.frontCover => -2,
          _BookLeaf.bookplate => -1,
          _BookLeaf.backCover => pages.length,
          null => index,
        },
        isCover: showingCover,
        isBackCover: showingBack,
        coverSurface: showingCover ? cover(back: showingBack) : null,
        previousIsCover:
            leaf == _BookLeaf.bookplate ||
            (leaf == null && hasBook && !hasBookplate && index == 0),
        nextIsCover:
            hasBook && !showingLeaf && !fresh && index == pages.length - 1,
        previousDirect: switch (leaf) {
          _BookLeaf.backCover => _needsDirectTurn(current),
          null =>
            index > 0 && _needsDirectTurn(pages[index - 1], from: current),
          _ => false,
        },
        nextDirect: switch (leaf) {
          null =>
            index + 1 < pages.length &&
                _needsDirectTurn(nextPage, from: current),
          _ => false,
        },
        directIncoming:
            !showingLeaf &&
            _needsDirectTurn(current) &&
            _firstPageView?.pageId != current.id,
        editing: c.editorFocused,
        composing: _editorComposing || c.composing,
        onTurn: _commitTurn,
        previous: previous,
        next: switch (leaf) {
          _BookLeaf.frontCover => hasBookplate ? bookplate() : firstPaper(),
          _BookLeaf.bookplate => firstPaper(),
          _BookLeaf.backCover => null,
          null =>
            hasBook && !fresh && index == pages.length - 1
                ? cover(back: true)
                : paper(nextPage, index + 1),
        },
        child: PaperSwipe(
          key: const ValueKey('paper-swipe'),
          touchOnly: !showingLeaf,
          onPrevious:
              canSwipe &&
                  (showingLeaf
                      ? leaf != _BookLeaf.frontCover
                      : hasBook || index > 0)
              ? () => _stepPage(-1)
              : null,
          onNext: canSwipe && !showingBack ? () => _stepPage(1) : null,
          onTurnOrigin: (origin) => _pageTurn.start(origin: origin),
          onTurnUpdate: _pageTurn.update,
          onTurnEnd: _pageTurn.end,
          onTurnCancel: _pageTurn.cancel,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: showingLeaf,
                child: _cafeNotebookRoute == null
                    ? paper(current, index, preview: false)
                    : const SizedBox.expand(),
              ),
              if (showingCover) cover(back: showingBack),
              if (leaf == _BookLeaf.bookplate) bookplate(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _insideBookplate(Book book, List<WritingPage> pages) {
    final style = _paperStyle(book);
    final recordCount = pages.map((page) => page.recordId).toSet().length;
    return PaperBackdrop(
      key: const ValueKey('inside-bookplate'),
      color: paperColors[style.paperIndex],
      grainOpacity: paperGrainOpacity[style.paperIndex],
      binding: style.bookDetails.binding,
      coverIndex: c.coverIndexFor(book),
      pagesAfter: pages.length,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextButton(
                  key: const ValueKey('open-bookshelf'),
                  onPressed: _collection,
                  child: const Text('책장'),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                children: [
                  Bookplate(
                    title: book.title,
                    owner: book.owner,
                    summary: '$recordCount편 · ${pages.length}쪽',
                    stockColor: paperColors[style.paperIndex],
                    choice: style.bookDetails.bookplate,
                    flower: style.bookDetails.pressedFlower,
                    onOwner: () => _editBookOwner(book),
                  ),
                ],
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _stepPage(-1),
                  child: const Text('앞표지'),
                ),
                TextButton(
                  onPressed: () => _stepPage(1),
                  child: Text(pages.isEmpty ? '첫 쪽 쓰기' : '첫 쪽 펼치기'),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _editBookOwner(Book book) async {
    final controller = c;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => BookOwnerDialog(owner: book.owner),
    );
    if (name != null && mounted && c == controller && !_accountLocked) {
      c.setBookOwner(book.id, name);
    }
  }

  Future<void> _reviewCafeWriting(String pageId, BuildContext context) async {
    final owner = c;
    if (_reviewOpening ||
        !_canLeaveInput() ||
        _pageNavigationBusy ||
        _accountLocked ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _reviewOpening = true;
    try {
      _blur();
      await owner.settled;
      if (!mounted ||
          !context.mounted ||
          c != owner ||
          _accountLocked ||
          owner.saveError != null ||
          page.id != pageId ||
          page.text.trim().isEmpty ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final style = _paperStyle(book);
      final savedPage = page;
      await Navigator.of(context).push<void>(
        paperSheetRoute(
          (_) => CafeStrokeReview(
            text: savedPage.text,
            inkRuns: savedPage.inkRuns,
            style: writingInkStyle(style, size: style.fontSize.clamp(18, 36)),
            paperColor: panelPaperColor(paperColors[style.paperIndex]),
            useStrokePaths: style.penMotion && style.useDevelopmentTypeface,
          ),
        ),
      );
    } finally {
      _reviewOpening = false;
    }
  }

  Widget _paperSurface(
    WritingPage currentPage,
    int index,
    int count,
    bool compact, {
    required bool preview,
    required bool navigationEnabled,
    Book? previewBook,
    bool previewFromTop = false,
    bool cafePreview = false,
    BuildContext? surfaceContext,
    VoidCallback? cafeBack,
    VoidCallback? onChooseCafeNotebook,
    VoidCallback? onCafePrevious,
    VoidCallback? onCafeNext,
    Widget Function(Widget paper, CafeNotebookLeafClipper outline)? turnPaper,
    CafeDeskPen deskPen = CafeDeskPen.fountain,
  }) {
    final context = surfaceContext ?? this.context;
    final record = c.library.records
        .where((r) => r.id == currentPage.recordId)
        .firstOrNull;
    final bookId = record?.bookId ?? (fresh ? draftBookId : null);
    final book =
        previewBook ??
        c.library.visibleBooks.where((b) => b.id == bookId).firstOrNull;
    final inheritedStyle = _paperStyle(book);
    final style =
        MediaQuery.sizeOf(context).shortestSide >= 600 &&
            inheritedStyle.fontSize == const WritingStyle().fontSize &&
            book?.writingTools.fontSize == null
        ? inheritedStyle.copy(fontSize: 23)
        : inheritedStyle;
    final safePadding = MediaQuery.paddingOf(context);
    final sideInset = math.max(safePadding.left, safePadding.right);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOverlap = math.max(
      0.0,
      keyboardInset - MediaQuery.viewPaddingOf(context).bottom,
    );
    // Mobile browsers may shrink the viewport instead of reporting an inset.
    final mobilePlatform =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    final mobileWeb = kIsWeb && mobilePlatform;
    final tool = preview ? PaperTool.writing : _toolFor(style);
    final showKeyboardDismiss =
        !preview &&
        tool == PaperTool.writing &&
        (keyboardInset > 0 || mobileWeb && editorFocus.hasFocus);
    final example = !preview && fresh && _guidedDraft?.page.id == currentPage.id
        ? _guidedDraft
        : null;
    final originals = preview
        ? const <RegisteredOriginal>[]
        : example != null
        ? [example.original]
        : originalsFor(
            c.library,
            bookId: bookId,
            recordId: currentPage.recordId,
          );
    final session = _cafeFocus;
    final focusRoom =
        !preview &&
            (cafeBack != null || session?.recordId == currentPage.recordId)
        ? session?.room
        : null;
    final focus = cafePreview || focusRoom != null;
    final editingAtCafe = cafeBack != null;
    final savedThought =
        !preview &&
            !focus &&
            record != null &&
            record.thought.trim().isNotEmpty &&
            c.library.volumePages(recordId: record.id).lastOrNull?.id ==
                currentPage.id
        ? record.thought
        : null;
    final canAddPages = !fresh || bookId != null;
    final needsWritingBook =
        !preview && !focus && !canAddPages && example == null && !userFresh;
    final showFirstExample =
        needsWritingBook &&
        !userFresh &&
        c.library.visibleBooks.isEmpty &&
        c.library.records.isEmpty &&
        c.library.pages.isEmpty &&
        c.library.trashedPages.isEmpty;
    // Some mobile browsers shrink the viewport without reporting an inset.
    // Restore the desk when the viewport grows back, even if focus is retained.
    final cafeCloseUp =
        focus &&
        (keyboardInset > 0 ||
            editorFocus.hasFocus && MediaQuery.sizeOf(context).height < 570);
    // Mobile web can keep focus after the keyboard is dismissed. A small
    // toolbar resize alone must not replace the inline guide.
    final viewport = MediaQuery.sizeOf(context);
    final fullSize = _unobscuredViewport;
    final resizedForKeyboard =
        mobileWeb &&
        editorFocus.hasFocus &&
        fullSize != null &&
        fullSize.width == viewport.width &&
        fullSize.height - viewport.height > 120;
    final typing =
        !preview &&
        (cafeCloseUp || keyboardInset > 0 || mobileWeb && editorFocus.hasFocus);
    // The system keyboard may close while the editable still owns focus.
    // Calendar discovery follows the actual keyboard and composition state.
    final canReviewSchedules =
        !preview &&
        !cafeCloseUp &&
        keyboardInset == 0 &&
        !resizedForKeyboard &&
        (mobilePlatform || !editorFocus.hasFocus) &&
        !_editorComposing &&
        !c.composing &&
        navigationEnabled &&
        !fresh;
    final schedules = canReviewSchedules
        ? pendingNoteSchedules(c.library, currentPage)
        : const <NoteSchedule>[];
    final savedScheduleCount = canReviewSchedules
        ? c.library.noteSchedules
              .where(
                (entry) => !entry.deleted && entry.pageId == currentPage.id,
              )
              .length
        : 0;
    final showBindAction =
        !typing &&
        !showKeyboardDismiss &&
        !_editorComposing &&
        record != null &&
        record.bookId == null &&
        currentPage.hasContent;
    final status = c.saveError != null
        ? '저장 실패'
        : record == null
        ? '자동 저장'
        : c.saving
        ? '저장 중'
        : '저장됨';
    Widget backdrop(Widget child, {bool atDesk = false}) => PaperBackdrop(
      key: atDesk || editingAtCafe ? const ValueKey('cafe-desk-scene') : null,
      atDesk: atDesk,
      deskCloseUp: atDesk && cafeCloseUp,
      binding: book == null
          ? const BookDetailChoice(enabled: false)
          : style.bookDetails.binding,
      color: paperColors[style.paperIndex],
      grainOpacity: paperGrainOpacity[style.paperIndex],
      coverIndex: book == null && !atDesk ? null : c.coverIndexFor(book),
      pagesBefore: index,
      pagesAfter: count - index - 1,
      child: child,
    );
    Widget frame(Widget child) => editingAtCafe
        ? backdrop(child)
        : focus
        ? ColoredBox(
            color: paperColors[style.paperIndex],
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: writingSurfaceMaxWidth,
                ),
                child: backdrop(child, atDesk: true),
              ),
            ),
          )
        : backdrop(child);
    final body = Stack(
      fit: StackFit.expand,
      clipBehavior: focus ? Clip.none : Clip.hardEdge,
      children: [
        if (preview)
          PageReadPreview(
            key: ValueKey((currentPage.id, previewFromTop)),
            page: currentPage,
            fromTop: previewFromTop,
            cafe: cafePreview,
            style: style,
          )
        else if (showFirstExample)
          _firstExamplePaper(style)
        else if (needsWritingBook)
          Center(
            child: FilledButton(
              onPressed: _chooseWritingBook,
              child: Text(
                c.library.visibleBooks.isNotEmpty ? '책 고르기' : '새 책 만들기',
              ),
            ),
          )
        else
          PageEditor(
            key: ValueKey('${currentPage.id}:${c.editorEpoch}'),
            page: example?.page ?? currentPage,
            style: style,
            focusNode: editorFocus,
            cafeFocus: focus,
            firstTranscription:
                c.savedFirstTranscriptionPageId == currentPage.id &&
                c.library.firstTranscriptionPageId == currentPage.id,
            cafeCloseUp: cafeCloseUp,
            deskPen: editingAtCafe
                ? CafeDeskPen.values.firstWhere(
                    (p) => p.writingPreset == style.penPreset,
                  )
                : deskPen,
            onCafeFreePage: focus && navigationEnabled
                ? () => _startCafeFreePage(currentPage.id)
                : null,
            onFindOriginal: focus && navigationEnabled
                ? () => _findDeskOriginal(context)
                : null,
            canReviewPhoto: () async =>
                navigationEnabled &&
                await _canReturnToWriting() &&
                page.id == currentPage.id &&
                !_pageNavigationBusy,
            showFirstWritingHint:
                fresh &&
                c.library.pages.isEmpty &&
                c.library.trashedPages.isEmpty &&
                originals.isEmpty,
            originals: originals,
            guidedOriginal: originals
                .where(
                  (item) =>
                      item.id ==
                      (example?.page ?? currentPage).guidedOriginalId,
                )
                .firstOrNull,
            keyboardOverlap: focus ? 0 : keyboardOverlap,
            keyboardActive: focus ? typing : resizedForKeyboard,
            selectionDock: _selectionDock,
            savedThought: savedThought,
            startAtTopRequest: _firstPageView?.pageId == currentPage.id
                ? _firstPageView?.request
                : null,
            reveal: _reveal?.pageId == currentPage.id
                ? (offset: _reveal!.offset, request: _reveal!.request)
                : null,
            onChanged: _edit,
            onHandwriting: (id, text, base, extent, scroll, sample) =>
                _edit(id, text, base, extent, scroll, handwriting: sample),
            onFontSizeChanged: (value) {
              if (!_editorComposing && !c.composing) {
                c.setWritingTools(bookId, BookWritingTools(fontSize: value));
              }
            },
            onEraseHighlight: c.erasePencilMark,
            onHighlight: c.addPencilMark,
            paperTool: tool,
            onEditingState: (focused, composing) {
              _editorComposing = composing;
              if (!composing) _showToolsInputNotice = false;
              c.setEditorState(focused: focused, isComposing: composing);
            },
          ),
        if (!preview && _showToolsInputNotice && _editorComposing)
          Positioned(
            left: 8,
            right: 8,
            bottom: (focus ? 0 : keyboardOverlap) + 4,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Semantics(
                  liveRegion: true,
                  child: Material(
                    color: appPaper,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        '입력을 마친 뒤 쓰기 도구를 열어 주세요.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (cafePreview) return body;
    final surface = frame(
      SafeArea(
        minimum: EdgeInsets.symmetric(horizontal: sideInset),
        maintainBottomViewPadding: true,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            focus ? 12 : 8,
            0,
            focus ? 12 : 8,
            focus ? keyboardOverlap : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (focus)
                CafeFocusHeader(
                  room: focusRoom!,
                  title: book?.title ?? '필사 책상',
                  onChooseNotebook: navigationEnabled
                      ? onChooseCafeNotebook
                      : null,
                  typing: typing,
                  editing: !preview && editorFocus.hasFocus,
                  inCafe: cafeBack != null,
                  onBack: cafeBack ?? (navigationEnabled ? _collection : null),
                  onCafe: cafeBack == null && navigationEnabled
                      ? () => _openCafeDesk(fromWriting: true)
                      : null,
                  onReview:
                      navigationEnabled && currentPage.text.trim().isNotEmpty
                      ? () => _reviewCafeWriting(currentPage.id, context)
                      : null,
                )
              else
                WritingHeader(
                  ribbon: style.bookDetails.ribbon,
                  bookmarked: book != null && record != null,
                  useDevelopmentTypeface:
                      c.library.style.useDevelopmentTypeface,
                  compact: compact,
                  editing: !preview && editorFocus.hasFocus,
                  bookTitle: book?.title,
                  loosePage: book == null && record != null,
                  onCollection: _collection,
                  onContents: book == null
                      ? null
                      : () => _collection(initialBookId: book.id),
                  onAdd: canAddPages
                      ? () => _appendPage(addAfterDraft: false)
                      : null,
                ),
              if (widget.sync != null &&
                  (widget.sync!.hasLegacy || widget.sync!.legacyError))
                TextButton(
                  onPressed: _syncInfo,
                  child: Text(
                    widget.sync!.legacyError
                        ? '이전 글을 읽지 못했어요 · 확인'
                        : '이 기기의 이전 글 가져오기',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              if (c.saveError != null)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xffffeee5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.only(left: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              '글을 저장하지 못했어요.\n앱을 닫기 전에 ‘다시 저장’을 눌러 주세요.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _retrySave,
                        child: const Text('다시 저장'),
                      ),
                    ],
                  ),
                ),
              if (_incoming != null || _recoveredPhoto != null)
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: _openPendingSource,
                        child: Text(
                          _recoveredPhoto != null ? '가져오던 사진 확인' : '공유한 원문 확인',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '받은 원문 지우기',
                      onPressed: _discardPendingSource,
                      icon: const Icon(CupertinoIcons.xmark, size: 16),
                    ),
                  ],
                ),
              Expanded(
                key: const ValueKey('writing-surface'),
                child: turnPaper == null
                    ? body
                    : turnPaper(
                        body,
                        CafeNotebookLeafClipper(
                          bound: book != null,
                          closeUp: false,
                        ),
                      ),
              ),
              if (schedules.isNotEmpty || savedScheduleCount > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      const Divider(color: line, height: 1),
                      ListTile(
                        key: const ValueKey('review-note-schedules'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(CupertinoIcons.calendar, size: 20),
                        title: Text(
                          schedules.isNotEmpty
                              ? '일정 ${schedules.length}개 발견'
                              : '담은 일정 $savedScheduleCount개',
                        ),
                        trailing: const Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
                        ),
                        onTap: () => _reviewNoteSchedules(currentPage.id),
                      ),
                    ],
                  ),
                ),
              if (showBindAction)
                Center(
                  child: TextButton.icon(
                    key: const ValueKey('bind-written-paper'),
                    onPressed: !preview && navigationEnabled
                        ? c.library.visibleBooks.isEmpty
                              ? _bindFirstBook
                              : () => _pages(bindDirectly: true)
                        : null,
                    icon: const Icon(CupertinoIcons.book, size: 17),
                    label: const Text('내 책에 담기'),
                  ),
                ),
              if (showFirstExample)
                _firstExampleActions()
              else
                Transform.translate(
                  offset: Offset(0, preview || focus ? 0 : -keyboardOverlap),
                  child: ValueListenableBuilder<PaperSelectionActions?>(
                    valueListenable: _selectionDock,
                    builder: (context, selection, footer) {
                      if (selection == null ||
                          preview ||
                          !editorFocus.hasFocus ||
                          !(focus ? typing : showKeyboardDismiss)) {
                        return footer!;
                      }
                      return SizedBox(
                        height: focus
                            ? kMinInteractiveDimension
                            : WritingFooter.heightFor(context),
                        child: Center(
                          child: PaperSelectionActionRow(
                            key: const ValueKey('paper-selection-menu'),
                            actions: selection,
                            docked: true,
                            onKeyboardDismiss: _editorComposing || c.composing
                                ? null
                                : _dismissWritingKeyboard,
                          ),
                        ),
                      );
                    },
                    child: focus
                        ? CafeFocusFooter(
                            status: status,
                            pageLabel: '${index + 1}',
                            typing: typing,
                            showPageTurns: cafeBack != null || cafePreview,
                            nextAddsPage: index + 1 >= count,
                            onPrevious: onCafePrevious,
                            onNext: onCafeNext,
                            onFindOriginal: navigationEnabled
                                ? () => _findDeskOriginal(context)
                                : null,
                            onTools: navigationEnabled
                                ? () => _menu(fromCafe: cafeBack != null)
                                : null,
                            onPages: navigationEnabled ? _pages : null,
                            onDismissKeyboard: _editorComposing || c.composing
                                ? null
                                : _dismissWritingKeyboard,
                          )
                        : WritingFooter(
                            ornament: style.bookDetails.ornament,
                            onMenu: _menu,
                            paperTool: tool,
                            onResumeWriting: () =>
                                setState(() => _paperTool = PaperTool.writing),
                            showKeyboardDismiss: showKeyboardDismiss,
                            onKeyboardDismiss: _editorComposing || c.composing
                                ? null
                                : _dismissWritingKeyboard,
                            onSource: navigationEnabled
                                ? () => _showOriginals()
                                : null,
                            failed: c.saveError != null,
                            pageLabel: '${index + 1}',
                            pageCount: count,
                            onPages: navigationEnabled ? _pages : null,
                            onPrevious:
                                navigationEnabled && (book != null || index > 0)
                                ? () => _stepPage(-1)
                                : null,
                            onNext: navigationEnabled && canAddPages
                                ? () => _stepPage(1)
                                : null,
                            onTurnStart: _pageTurn.start,
                            onTurnUpdate: _pageTurn.update,
                            onTurnEnd: _pageTurn.end,
                            onTurnCancel: _pageTurn.cancel,
                            status: status,
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (preview) return surface;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () {
        if (editorFocus.hasFocus) {
          _dismissWritingKeyboard();
        }
      },
      child: surface,
    );
  }

  void _syncInfo() {
    if (widget.sync == null || !widget.sync!.available) {
      _archive();
      return;
    }
    editorFocus.unfocus();
    c.setEditorState(focused: false, isComposing: false);
    final sync = widget.sync!;
    Navigator.of(context).push(
      paperPanelRoute<void>(
        (_) => AnimatedBuilder(
          animation: sync,
          builder: (context, _) => PaperPanel(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 6, 28, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PaperPanelHeader('다른 기기에서 이어 쓰기'),
                  const SizedBox(height: 20),
                  Text(
                    sync.message,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.8,
                      color: ink,
                    ),
                  ),
                  if (sync.signedIn) ...[
                    const SizedBox(height: 8),
                    Text(
                      sync.context.account!.email.isEmpty
                          ? '같은 ChatGPT 계정의 PC·모바일 책장'
                          : sync.context.account!.email,
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    '기기에 먼저 저장하고, 연결되면 계정에 보관합니다.\n서로 다르게 고친 문장은 ‘충돌 보관’ 필사로 남깁니다.',
                    style: TextStyle(fontSize: 12, height: 1.9, color: muted),
                  ),
                  if (sync.conflictCopies > 0) ...[
                    const SizedBox(height: 14),
                    Text(
                      '겹쳐 수정한 기록 ${sync.conflictCopies}편을 따로 보관했습니다.',
                      style: const TextStyle(fontSize: 12, color: burgundy),
                    ),
                  ],
                  if (sync.legacyError) ...[
                    const SizedBox(height: 14),
                    const Text(
                      '기존 기기 기록을 읽지 못했습니다. 원본은 그대로 보관하며, 빈 기록으로 덮어쓰지 않습니다.',
                      style: TextStyle(
                        fontSize: 12,
                        color: burgundy,
                        height: 1.8,
                      ),
                    ),
                  ],
                  if (sync.hasLegacy) ...[
                    const SizedBox(height: 22),
                    const Divider(color: line),
                    const SizedBox(height: 8),
                    Text(
                      '이 기기의 기존 기록 ${sync.legacyBooks}권 · 필사 ${sync.legacyRecords}편',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      '계정 책장에 합쳐 가져옵니다. 기존 기기 기록도 그대로 보관합니다.',
                      style: TextStyle(fontSize: 12, color: muted, height: 1.8),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: sync.busy ? null : sync.importLegacy,
                        child: const Text('이 기기 기록 가져오기'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: sync.busy
                          ? null
                          : sync.signedIn && sync.phase != 'sign_in_required'
                          ? sync.syncNow
                          : sync.context.signIn,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        sync.busy
                            ? '동기화 중'
                            : sync.signedIn && sync.phase != 'sign_in_required'
                            ? '지금 동기화'
                            : 'ChatGPT로 로그인',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _archive({Book? selectedBook}) async {
    if (_accountLocked || !_canLeaveInput()) return;
    _blur();
    final owner = c;
    final targetBook = selectedBook ?? book;
    final panel = panelPaperColor(
      paperColors[_paperStyle(targetBook).paperIndex],
    );
    await Navigator.of(context).push(
      paperPanelRoute<void>(
        (_) => PaperPanel(
          color: panel,
          child: ArchiveSheet(
            controller: owner,
            canAccess: () => mounted && c == owner && !_accountLocked,
            openCafeStore: owner.store is CafeSpaceStoreProvider
                ? () => _openCafeRoom(owner)
                : null,
            record: selectedBook == null ? record : null,
            book: targetBook,
          ),
        ),
        color: panel,
      ),
    );
  }
}
