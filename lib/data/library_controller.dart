import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'model.dart';
import 'note_schedule_candidates.dart';
import 'store.dart';
import 'shelf_placements.dart';
import 'library_backup.dart';
import 'original_removals.dart';
import 'writing_title.dart';
import '../source/originals.dart';
import '../source/photo_lines.dart';
import '../source/page_originals.dart';
import '../source/transcription_comparison.dart';

// A pending caret/selection snapshot may absorb newer position-only edits
// until its write starts. Content and other operations retain their order.
class _PositionWrite {
  _PositionWrite(this.snapshot, this.revision);
  Library snapshot;
  int revision;
}

class LibraryController extends ChangeNotifier {
  static const legacyNotebookId = '43f5a710-9efc-4a38-bb13-cec175a96266';
  static const _archiveTitle = '이전 필사';

  static Library _convertLegacyNotebook(
    Library input, {
    required bool includeLoose,
  }) {
    final previous = input.books
        .where((book) => book.id == legacyNotebookId)
        .firstOrNull;
    bool isLegacyLoose(WritingRecord record) =>
        record.bookId == null && !record.keepWithoutBook;
    final loose =
        includeLoose &&
        previous?.isTrashed != true &&
        input.records.any(isLegacyLoose);
    final rename = previous?.title == '연습장';
    if (!loose && !rename) return input;
    final converted = input.copy(
      books: [
        for (final book in input.books)
          if (rename && book.id == legacyNotebookId)
            book.copy(title: _archiveTitle)
          else
            book,
        if (previous == null)
          const Book(id: legacyNotebookId, title: _archiveTitle),
      ],
      records: loose
          ? [
              for (final record in input.records)
                isLegacyLoose(record)
                    ? record.copy(bookId: legacyNotebookId)
                    : record,
            ]
          : null,
    );
    return converted
        .copy(
          bookPositions: converted.validBookPositions(converted.bookPositions),
        )
        .rememberActiveBookPosition();
  }

  void convertLegacyNotebook({bool includeLoose = true}) {
    if (_disposed || saveError != null) return;
    final next = _convertLegacyNotebook(library, includeLoose: includeLoose);
    if (identical(next, library)) return;
    _publish(
      next,
      positionChanged:
          next.activeRecord?.bookId != library.activeRecord?.bookId,
    );
  }

  LibraryController(this.store, Library library)
    : _savedFirstTranscriptionPageId = library.firstTranscriptionPageId,
      library = library.bookPositions.containsKey(library.activeRecord?.bookId)
          ? library
          : library.rememberActiveBookPosition();

  final LibraryStore store;
  Library library;
  String? _savedFirstTranscriptionPageId;
  String? get savedFirstTranscriptionPageId => _savedFirstTranscriptionPageId;
  String? saveError;
  bool saving = false;
  bool _disposed = false;
  int _revision = 0;
  int editorEpoch = 0;
  int localGeneration = 0;
  int positionGeneration = 0;
  bool editorFocused = false, composing = false;
  double shelfViewportWidth = 390;
  Future<void> _tail = Future.value();
  _PositionWrite? _pendingPositionWrite;
  String _id() => const Uuid().v4();
  String _today() => DateTime.now().toIso8601String().substring(0, 10);
  Future<void> get settled => _tail;

  Library _touchBooks(Library snapshot, Iterable<String?> ids) {
    final affected = ids.nonNulls.toSet();
    if (affected.isEmpty) return snapshot;
    final now = DateTime.now().millisecondsSinceEpoch;
    return snapshot.copy(
      books: [
        for (final book in snapshot.books)
          if (affected.contains(book.id)) book.copy(modifiedAt: now) else book,
      ],
    );
  }

  void editThought(String recordId, String text) {
    final record = library.records.where((r) => r.id == recordId).firstOrNull;
    if (record == null || record.thought == text) return;
    _publish(
      library.copy(
        records: [
          for (final r in library.records)
            if (r.id == recordId) r.copy(thought: text) else r,
        ],
      ),
    );
  }

  void _publish(
    Library next, {
    bool fromSync = false,
    bool positionChanged = false,
    bool placeNewBooks = true,
    bool positionOnly = false,
  }) {
    if (!fromSync && placeNewBooks) next = _placeNewWritingBooks(next);
    next = _preserveShelfBeforeBookChange(next);
    if (!fromSync) {
      localGeneration++;
    }
    if (positionChanged) {
      positionGeneration++;
      next = next.copy(sync: next.sync.copy(positionDirty: true));
    }
    if (!fromSync) {
      if (next.activePageId != library.activePageId ||
          (!identical(next.records, library.records) &&
              next.activeRecord?.bookId != library.activeRecord?.bookId)) {
        next = next.rememberActiveBookPosition();
      }
      if (!identical(next.records, library.records)) {
        next = next.copy(
          bookPositions: next.validBookPositions(next.bookPositions),
        );
      }
    }
    library = next;
    final revision = ++_revision;
    saving = true;
    final pending = _pendingPositionWrite;
    if (positionOnly && pending != null) {
      pending.snapshot = next;
      pending.revision = revision;
      notifyListeners();
      return;
    }
    final write = _PositionWrite(next, revision);
    _pendingPositionWrite = positionOnly ? write : null;
    _tail = _tail.then((_) async {
      if (identical(_pendingPositionWrite, write)) {
        _pendingPositionWrite = null;
      }
      final snapshot = write.snapshot;
      final revision = write.revision;
      try {
        await store.save(snapshot);
        _savedFirstTranscriptionPageId = snapshot.firstTranscriptionPageId;
        if (revision == _revision) {
          saving = false;
          saveError = null;
        }
      } catch (_) {
        if (revision == _revision) {
          saving = false;
          saveError = '저장하지 못했습니다. 앱을 닫지 말고 다시 시도해 주세요.';
        }
      }
      if (!_disposed) {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void setEditorState({required bool focused, required bool isComposing}) {
    if (editorFocused == focused && composing == isComposing) {
      return;
    }
    editorFocused = focused;
    composing = isComposing;
    if (!_disposed) {
      notifyListeners();
    }
  }

  bool canApplySync(Library next) {
    if (!editorFocused && !composing) {
      return true;
    }
    final before = library.activePage, after = next.activePage;
    return before?.id == after?.id &&
        before?.text == after?.text &&
        before?.base == after?.base &&
        before?.extent == after?.extent;
  }

  Future<bool> applySync(Library next) async {
    if (!canApplySync(next)) {
      return false;
    }
    final before = library.activePage, after = next.activePage;
    if (before?.id == after?.id &&
        (before?.text != after?.text ||
            before?.base != after?.base ||
            before?.extent != after?.extent ||
            before?.scroll != after?.scroll)) {
      editorEpoch++;
    }
    final converted = _convertLegacyNotebook(next, includeLoose: false);
    _publish(
      converted.copy(lastBackupAt: library.lastBackupAt),
      fromSync: identical(converted, next),
    );
    await settled;
    return saveError == null;
  }

  void importLocal(Library next) => _publish(
    _convertLegacyNotebook(
      next,
      includeLoose: false,
    ).copy(lastBackupAt: library.lastBackupAt),
    positionChanged: true,
    placeNewBooks: false,
  );

  void recordBackupExport(DateTime createdAt) =>
      _publish(library.copy(lastBackupAt: createdAt.toUtc()), fromSync: true);

  Future<bool> restoreBackup(
    Library backup, {
    void Function(BackupRestoreIds)? onRestoredIds,
  }) async {
    final next = mergeBackup(
      library,
      _convertLegacyNotebook(backup, includeLoose: false),
      onRestoredIds: onRestoredIds,
    );
    _publish(next, positionChanged: next.activePageId != library.activePageId);
    await settled;
    return saveError == null;
  }

  void setSource(String recordId, String source) => _publish(
    library.copy(
      records: library.records
          .map(
            (r) => r.id == recordId
                ? r.copy(
                    source: source,
                    sourceParagraph: r.source == source ? r.sourceParagraph : 0,
                  )
                : r,
          )
          .toList(),
    ),
  );

  void setSourceParagraph(String recordId, String source, int index) {
    final record = library.records.where((r) => r.id == recordId).firstOrNull;
    if (record == null ||
        record.source != source ||
        index < 0 ||
        record.sourceParagraph == index) {
      return;
    }
    _publish(
      library.copy(
        records: [
          for (final r in library.records)
            if (r.id == recordId) r.copy(sourceParagraph: index) else r,
        ],
      ),
    );
  }

  RegisteredOriginal? registerOriginal({
    String? bookId,
    WritingPage? page,
    required String text,
    required String citation,
    String? photoId,
    List<double>? photoRegion,
    bool isFullPage = false,
    PencilMark? writingRange,
    List<OriginalPhotoLine> photoLines = const [],
  }) {
    final id = _id();
    final registered = registerOriginals(
      bookId: bookId,
      page: page,
      passages: [text],
      citation: citation,
      deliveryId: id,
      photoId: photoId,
      photoRegion: photoRegion,
      isFullPage: isFullPage,
      writingRange: writingRange,
      photoLines: photoLines,
    );
    if (!registered) return null;
    final originals = bookId != null
        ? library.visibleBooks.firstWhere((book) => book.id == bookId).originals
        : library.records
              .firstWhere((record) => record.id == page!.recordId)
              .originals;
    return originals.last;
  }

  bool registerOriginals({
    String? bookId,
    WritingPage? page,
    required List<String> passages,
    required String citation,
    String? deliveryId,
    String? photoId,
    List<double>? photoRegion,
    bool isFullPage = false,
    PencilMark? writingRange,
    List<OriginalPhotoLine> photoLines = const [],
  }) {
    final registeredAt = DateTime.now().millisecondsSinceEpoch;
    final originals = [
      for (final (index, text) in passages.indexed)
        RegisteredOriginal(
          index == 0 ? deliveryId ?? _id() : _id(),
          text,
          citation: citation,
          registeredAt: registeredAt,
          photoId: photoId,
          photoRegion: photoRegion,
          isFullPage: isFullPage,
          writingRange: writingRange,
          photoLines: photoLines,
        ),
    ];
    if (originals.isEmpty || !RegisteredOriginal.validList(originals)) {
      return false;
    }
    if (bookId != null) {
      final book = library.visibleBooks
          .where((b) => b.id == bookId)
          .firstOrNull;
      if (book == null ||
          (deliveryId != null &&
              book.originals.any((o) => o.id == deliveryId))) {
        return false;
      }
      _publish(
        library.copy(
          books: [
            for (final item in library.books)
              item.id == bookId
                  ? item.copy(originals: [...item.originals, ...originals])
                  : item,
          ],
        ),
      );
      return true;
    }
    if (page == null) return false;
    if (!library.records.any((record) => record.id == page.recordId)) {
      saveDraft(page, originals: originals, keepBlank: true);
      return true;
    }
    _publish(
      library.copy(
        records: [
          for (final record in library.records)
            record.id == page.recordId
                ? record.copy(originals: [...record.originals, ...originals])
                : record,
        ],
      ),
    );
    return true;
  }

  static const _originalRegistrationError = '원문을 저장하지 못했어요. 다시 담아 주세요.';

  /// Keep the registration form and its draft until the snapshot is on disk.
  Future<RegisteredOriginal?> saveNewOriginal({
    required String? bookId,
    required WritingPage? page,
    required RegisteredOriginal original,
    (String title, String author)? newBook,
  }) async {
    await settled;
    if (_disposed ||
        editorFocused ||
        composing ||
        (saveError != null && saveError != _originalRegistrationError) ||
        !RegisteredOriginal.validList([original])) {
      return null;
    }
    final Library next;
    var activeChanged = false;
    if (newBook case (final title, final author)) {
      if (bookId != null || page != null || title.trim().isEmpty) return null;
      final book = Book(
        id: _id(),
        title: title.trim(),
        author: author.trim(),
        originals: [original],
      );
      next = library.copy(books: [...library.books, book]);
    } else if (bookId != null) {
      final book = library.visibleBooks
          .where((b) => b.id == bookId)
          .firstOrNull;
      if (book == null || book.originals.any((o) => o.id == original.id)) {
        return null;
      }
      next = library.copy(
        books: [
          for (final item in library.books)
            if (item.id == bookId)
              item.copy(originals: [...item.originals, original])
            else
              item,
        ],
      );
    } else {
      if (page == null) return null;
      final record = library.records
          .where((r) => r.id == page.recordId)
          .firstOrNull;
      if (record == null) {
        activeChanged = true;
        next = library.copy(
          records: [
            ...library.records,
            WritingRecord(
              id: page.recordId,
              title: '필사 ${library.records.length + 1}',
              originals: [original],
            ),
          ],
          pages: [
            ...library.pages,
            page.withDetails(writtenOn: page.writtenOn ?? _today()),
          ],
          activePageId: page.id,
          writing: true,
        );
      } else {
        if (record.originals.any((o) => o.id == original.id)) return null;
        next = library.copy(
          records: [
            for (final item in library.records)
              if (item.id == record.id)
                item.copy(originals: [...item.originals, original])
              else
                item,
          ],
        );
      }
    }
    return await _saveBeforePublishing(
          next,
          error: _originalRegistrationError,
          activeChanged: activeChanged,
        )
        ? original
        : null;
  }

  /// Commit the original and its first transcription page together.
  Future<bool> saveImportedTranscription({
    required WritingPage draft,
    required String? bookId,
    required String looseRecordId,
    required RegisteredOriginal original,
    ({String title, int coverIndex})? newBook,
  }) async {
    await settled;
    if (_disposed ||
        editorFocused ||
        composing ||
        (saveError != null && saveError != _originalRegistrationError) ||
        (!original.canTranscribe && original.photoId == null) ||
        !RegisteredOriginal.validList([original]) ||
        library.records.any((record) => record.id == draft.recordId)) {
      return false;
    }
    if (newBook != null &&
        (bookId != null ||
            newBook.title.trim().isEmpty ||
            newBook.coverIndex < 0 ||
            newBook.coverIndex >= 3)) {
      return false;
    }
    final created = newBook == null
        ? null
        : Book(
            id: _id(),
            title: newBook.title.trim(),
            author: '',
            coverIndex: newBook.coverIndex,
            modifiedAt: DateTime.now().millisecondsSinceEpoch,
            originals: [original],
          );
    final book =
        created ??
        library.visibleBooks.where((item) => item.id == bookId).firstOrNull;
    if (bookId != null && book == null) return false;
    final targetBookId = book?.id;

    final page = attachedPage(draft, original).withDetails(writtenOn: _today());
    final record = WritingRecord(
      id: page.recordId,
      bookId: targetBookId,
      keepWithoutBook: targetBookId == null,
      title: originalWritingTitle(original),
      originals: book == null
          ? [
              ...originalsFor(library, bookId: null, recordId: looseRecordId),
              original,
            ]
          : const [],
    );
    final next = library
        .copy(
          books: created != null
              ? [...library.books, created]
              : book == null
              ? null
              : [
                  for (final item in library.books)
                    if (item.id == targetBookId)
                      item.copy(originals: [...item.originals, original])
                    else
                      item,
                ],
          records: [...library.records, record],
          pages: [...library.pages, page],
          activePageId: page.id,
          writing: true,
        )
        .rememberActiveBookPosition();
    return _saveBeforePublishing(
      next,
      error: _originalRegistrationError,
      activeChanged: true,
    );
  }

  static const _notebookImportError = '노트를 저장하지 못했어요. 다시 시도해 주세요.';

  /// A photograph of the writer's own page is a new writing record, without
  /// registering it as a transcription source or replacing existing writing.
  Future<bool> saveImportedNotebook({
    required WritingPage draft,
    required String? bookId,
    required String text,
    required NotebookPhoto photo,
  }) async {
    await settled;
    if (_disposed ||
        editorFocused ||
        composing ||
        (saveError != null && saveError != _notebookImportError) ||
        !photo.isValid ||
        text.length > 50000 ||
        library.records.any((record) => record.id == draft.recordId) ||
        (bookId != null &&
            !library.visibleBooks.any((book) => book.id == bookId))) {
      return false;
    }
    final page = WritingPage(
      id: draft.id,
      recordId: draft.recordId,
      number: 1,
      text: text,
      base: text.length,
      extent: text.length,
      writtenOn: _today(),
      notebookPhoto: photo,
    );
    final record = WritingRecord(
      id: page.recordId,
      title: '',
      bookId: bookId,
      keepWithoutBook: bookId == null,
    );
    final next = _touchBooks(
      library
          .copy(
            records: [...library.records, record],
            pages: [...library.pages, page],
            activePageId: page.id,
            writing: true,
          )
          .rememberActiveBookPosition(),
      [bookId],
    );
    return _saveBeforePublishing(
      next,
      error: _notebookImportError,
      activeChanged: true,
    );
  }

  static const _originalDeleteError = '원문 삭제를 저장하지 못했어요. 다시 시도해 주세요.';

  Future<bool> deleteOriginal({
    required String? bookId,
    required String recordId,
    required RegisteredOriginal original,
  }) async {
    await settled;
    if (_disposed ||
        editorFocused ||
        composing ||
        (saveError != null && saveError != _originalDeleteError)) {
      return false;
    }
    final stillListed =
        originalsFor(library, bookId: bookId, recordId: recordId).any(
          (item) =>
              item.id == original.id &&
              item.text == original.text &&
              item.citation == original.citation &&
              item.photoId == original.photoId,
        );
    if (!stillListed) return false;
    final next = applyOriginalRemovals(library, [
      ...library.originalRemovals,
      ...removalKeysFor(
        library,
        original: original,
        bookId: bookId,
        recordId: recordId,
      ),
    ]);
    return _saveBeforePublishing(next, error: _originalDeleteError);
  }

  static const _originalEditError = '원문 수정을 저장하지 못했어요. 다시 시도해 주세요.';

  Future<RegisteredOriginal?> saveOriginalEdit({
    required String? bookId,
    required String recordId,
    required RegisteredOriginal original,
    required String text,
    required String citation,
    OriginalExtraction? extraction,
  }) async {
    await settled;
    if (_disposed ||
        editorFocused ||
        composing ||
        (saveError != null && saveError != _originalEditError)) {
      return null;
    }
    final latest = originalsFor(library, bookId: bookId, recordId: recordId)
        .where(
          (item) =>
              item.id == original.id &&
              item.text == original.text &&
              item.citation == original.citation &&
              item.photoId == original.photoId,
        )
        .firstOrNull;
    if (latest == null ||
        (extraction != null &&
            (latest.canTranscribe || latest.photoId == null))) {
      return null;
    }
    final edited = editOriginal(latest, text, citation, extraction: extraction);
    if (!RegisteredOriginal.validList([edited])) return null;
    if (extraction == null &&
        text == latest.text &&
        citation == latest.citation) {
      return latest;
    }
    final next = editOriginalInScope(
      library,
      original: latest,
      bookId: bookId,
      recordId: recordId,
      text: text,
      citation: citation,
      newId: _id,
      extraction: extraction,
    );
    final saved = originalsFor(next, bookId: bookId, recordId: recordId)
        .where(
          (item) =>
              item.text == text &&
              item.citation == citation &&
              item.photoId == latest.photoId &&
              listEquals(item.photoRegion, edited.photoRegion),
        )
        .firstOrNull;
    if (saved == null) return null;
    return await _saveBeforePublishing(next, error: _originalEditError)
        ? saved
        : null;
  }

  Future<bool> saveOriginalReflection({
    required String? bookId,
    required String recordId,
    required RegisteredOriginal original,
    required OriginalReflection? reflection,
  }) => _saveOriginal(
    bookId: bookId,
    recordId: recordId,
    original: original,
    updated: original.withReflection(reflection),
  );

  Future<bool> _saveOriginal({
    required String? bookId,
    required String recordId,
    required RegisteredOriginal original,
    required RegisteredOriginal updated,
  }) async {
    if (!RegisteredOriginal.validList([updated])) return false;
    final book = library.visibleBooks
        .where((book) => book.id == bookId)
        .firstOrNull;
    final records = library.records.where(
      (record) =>
          bookId == null ? record.id == recordId : record.bookId == bookId,
    );
    final record = records
        .where(
          (record) => record.originals.any((item) => item.id == original.id),
        )
        .firstOrNull;

    List<RegisteredOriginal> replace(List<RegisteredOriginal> values) => {
      for (final item in values) item.id: item,
      updated.id: updated,
    }.values.toList();

    if (book != null &&
        (record == null ||
            book.originals.any((item) => item.id == original.id))) {
      _publish(
        library.copy(
          books: [
            for (final item in library.books)
              item.id == book.id
                  ? book.copy(originals: replace(book.originals))
                  : item,
          ],
        ),
      );
    } else {
      final target = record ?? records.firstOrNull;
      if (target == null) return false;
      _publish(
        library.copy(
          records: [
            for (final item in library.records)
              item.id == target.id
                  ? target.copy(originals: replace(target.originals))
                  : item,
          ],
        ),
      );
    }
    await settled;
    return saveError == null;
  }

  void setStyle(WritingStyle style) {
    final before = library.style;
    final next = style.ink == before.ink
        ? library
        : library.rememberPageInk(
            (book) =>
                book == null ||
                book.writingTools.applyTo(before).ink !=
                    book.writingTools.applyTo(style).ink,
          );
    _publish(next.copy(style: style));
  }

  void setWritingTools(String? bookId, BookWritingTools changes) {
    if (!changes.isValid || changes.isEmpty || composing || saveError != null) {
      return;
    }
    if (bookId == null) {
      setStyle(
        changes
            .applyTo(library.style)
            .copy(
              fontSizeExplicit:
                  changes.fontSize != null || library.style.fontSizeExplicit,
            ),
      );
    } else {
      final book = library.visibleBooks
          .where((b) => b.id == bookId)
          .firstOrNull;
      if (book != null) {
        _saveBookWritingTools(book, book.writingTools.withChanges(changes));
      }
    }
  }

  void resetBookWritingTools(String bookId) {
    if (composing || saveError != null) return;
    final book = library.visibleBooks.where((b) => b.id == bookId).firstOrNull;
    if (book != null && !book.writingTools.isEmpty) {
      _saveBookWritingTools(book, const BookWritingTools());
    }
  }

  void _saveBookWritingTools(Book book, BookWritingTools tools) {
    final next = tools.applyTo(library.style).ink == styleFor(book).ink
        ? library
        : library.rememberPageInk((value) => value?.id == book.id);
    _publish(
      next.copy(
        books: [
          for (final value in next.books)
            if (value.id == book.id) value.copy(writingTools: tools) else value,
        ],
      ),
    );
  }

  int coverIndexFor(Book? book) {
    if (book == null) return 0;
    final position = library.books.indexWhere((b) => b.id == book.id);
    return book.coverIndex ?? (position < 0 ? 0 : position % 3);
  }

  BookDetailsStyle detailsFor(Book? book) {
    var details = library.style.bookDetails;
    if (book == null) return details;
    for (final entry in book.detailOverrides.entries) {
      details = details.withChoice(entry.key, entry.value);
    }
    return details;
  }

  WritingStyle styleFor(Book? book) {
    if (book == null) return library.style;
    return book.writingTools
        .applyTo(library.style)
        .copy(paperIndex: book.paperIndex, bookDetails: detailsFor(book));
  }

  // Automatic placements used to follow the active writing book. Store the
  // arrangement the reader already sees before changing the active book.
  Library _preserveShelfBeforeBookChange(Library next) {
    if (next.activeRecord?.bookId == library.activeRecord?.bookId ||
        library.visibleBooks.every((book) => book.shelfPlacement != null)) {
      return next;
    }
    final placements = resolveShelfPlacements(library);
    return next.copy(
      books: [
        for (final book in next.books)
          if (book.shelfPlacement == null && placements.containsKey(book.id))
            book.copy(shelfPlacement: placements[book.id])
          else
            book,
      ],
      sourceBooks: [
        for (final book in next.sourceBooks)
          if (book.placement == null && placements.containsKey(book.id))
            book.copy(
              placement: placements[book.id],
              usesLegacyShelfOrder: false,
            )
          else
            book,
      ],
    );
  }

  Library _placeNewWritingBooks(Library next) {
    if (identical(next.books, library.books)) return next;
    final previousIds = library.books.map((book) => book.id).toSet();
    final additions = next.visibleBooks.where(
      (book) =>
          !previousIds.contains(book.id) &&
          book.id != legacyNotebookId &&
          book.shelfPlacement == null,
    );
    if (additions.isEmpty) return next;
    final placements = resolveShelfPlacements(library);
    // The first notebook uses the existing large cover and daily slip layout.
    if (placements.isEmpty) return next;
    final preferred = next.visibleBooks.length > 5
        ? ShelfDisplay.spine
        : ShelfDisplay.cover;
    final metrics = ShelfMetrics(shelfViewportWidth);
    for (final book in additions) {
      placeNewShelfBook(
        placements,
        book.id,
        metrics: metrics,
        preferred: preferred,
      );
    }
    return _withShelfPlacements(next, placements);
  }

  Library _withShelfPlacements(
    Library snapshot,
    Map<String, ShelfPlacement> placements,
  ) => snapshot.copy(
    books: [
      for (final book in snapshot.books)
        book.copy(shelfPlacement: placements[book.id]),
    ],
    sourceBooks: [
      for (final book in snapshot.sourceBooks)
        book.copy(placement: placements[book.id], usesLegacyShelfOrder: false),
    ],
  );

  void saveShelfPlacements(Map<String, ShelfPlacement> placements) {
    if (_disposed || placements.isEmpty) return;
    _publish(_withShelfPlacements(library, placements));
  }

  Future<bool> saveWorksShelfOrder(List<String> order) {
    if (_disposed || composing || saving || saveError != null) {
      return Future.value(false);
    }
    return _saveBeforePublishing(
      library.copy(worksShelfOrder: List.unmodifiable(order)),
      error: null,
    );
  }

  static const _sourceShelfError = '책장에 변경을 저장하지 못했어요.';

  Future<bool> setShelfSourceBook(ShelfSourceBook book, {required bool saved}) {
    if (_disposed ||
        composing ||
        saving ||
        !book.isValid ||
        (saveError != null && saveError != _sourceShelfError)) {
      return Future.value(false);
    }
    final exists = library.sourceBooks.any((entry) => entry.key == book.key);
    if (exists == saved) return Future.value(true);
    final next = library.copy(
      sourceBooks: [
        for (final entry in library.sourceBooks)
          if (entry.key != book.key) entry,
        if (saved) book,
      ],
    );
    final placements = resolveShelfPlacements(library);
    if (saved) {
      placeNewShelfBook(
        placements,
        book.id,
        metrics: ShelfMetrics(shelfViewportWidth),
        preferred: ShelfDisplay.cover,
        first: true,
      );
    }
    return _saveBeforePublishing(
      _withShelfPlacements(next, placements),
      error: _sourceShelfError,
    );
  }

  void rememberShelfSourceEdition(String key, String edition) {
    if (_disposed || saveError != null) return;
    final saved = library.sourceBooks
        .where((book) => book.key == key)
        .firstOrNull;
    if (saved == null || saved.edition == edition) return;
    _publish(
      library.copy(
        sourceBooks: [
          for (final book in library.sourceBooks)
            if (book.key == key) book.copy(edition: edition) else book,
        ],
      ),
    );
  }

  Future<bool> saveBookAppearance(
    String id, {
    int? coverIndex,
    int? paperIndex,
    required bool useDefaultPaper,
    required Map<BookDetailKind, BookDetailChoice?> changes,
  }) async {
    final book = library.visibleBooks
        .where((entry) => entry.id == id)
        .firstOrNull;
    if (book == null) return false;
    final overrides = {...book.detailOverrides};
    for (final entry in changes.entries) {
      final choice = entry.value;
      if (choice == null) {
        overrides.remove(entry.key);
      } else {
        overrides[entry.key] = choice;
      }
    }
    final updated = book.copy(
      coverIndex: coverIndex,
      paperIndex: paperIndex,
      useDefaultPaper: useDefaultPaper,
      detailOverrides: Map.unmodifiable(overrides),
    );
    _publish(
      library.copy(
        books: [
          for (final entry in library.books)
            if (entry.id == id) updated else entry,
        ],
      ),
    );
    await settled;
    return saveError == null;
  }

  void setBookMaterials(
    String id, {
    int? coverIndex,
    int? paperIndex,
    bool useDefaultPaper = false,
  }) => _publish(
    library.copy(
      books: library.books
          .map(
            (b) => b.id == id
                ? b.copy(
                    coverIndex: coverIndex,
                    paperIndex: paperIndex,
                    useDefaultPaper: useDefaultPaper,
                  )
                : b,
          )
          .toList(),
    ),
  );

  void setRecordTitle(String id, String title) {
    if (_disposed || composing || saveError != null) return;
    final name = title.trim();
    final record = library.records.where((r) => r.id == id).firstOrNull;
    if (record == null ||
        name.isEmpty ||
        (record.title == name && record.titleIsManual)) {
      return;
    }
    _publish(
      library.copy(
        records: [
          for (final item in library.records)
            if (item.id == id)
              item.copy(title: name, titleIsManual: true)
            else
              item,
        ],
      ),
    );
  }

  void setBookTitle(String id, String title) {
    final name = title.trim();
    final book = library.visibleBooks
        .where((book) => book.id == id)
        .firstOrNull;
    if (book == null || name.isEmpty || book.title == name) return;
    _publish(
      library.copy(
        books: [
          for (final entry in library.books)
            if (entry.id == id)
              entry.copy(
                title: name,
                modifiedAt: DateTime.now().millisecondsSinceEpoch,
              )
            else
              entry,
        ],
      ),
    );
  }

  void setBookOwner(String id, String owner) => _publish(
    library.copy(
      books: library.books
          .map((b) => b.id == id ? b.copy(owner: owner.trim()) : b)
          .toList(),
    ),
  );

  void addPencilMark(String id, int start, int end) =>
      _applyPencilMark(id, start, end, erase: false);

  void togglePencilMark(String id, int start, int end) =>
      _applyPencilMark(id, start, end, erase: null);

  void erasePencilMark(String id, int start, int end) =>
      _applyPencilMark(id, start, end, erase: true);

  void _applyPencilMark(String id, int start, int end, {required bool? erase}) {
    if (composing) return;
    final page = library.pages.where((p) => p.id == id).firstOrNull;
    if (page == null || start < 0 || end <= start || end > page.text.length) {
      return;
    }
    final marks = page.pencilMarks;
    final covered = marks.any((m) => m.start <= start && m.end >= end);
    final removing = erase ?? covered;
    if (removing
        ? !marks.any((m) => m.start < end && start < m.end)
        : covered) {
      return;
    }
    final next = removing
        ? [
            for (final m in marks) ...[
              if (m.end <= start || m.start >= end)
                m
              else ...[
                if (m.start < start) PencilMark(m.start, start),
                if (m.end > end) PencilMark(end, m.end),
              ],
            ],
          ]
        : PencilMark.normalize([...marks, PencilMark(start, end)]);
    _publish(
      library.copy(
        pages: library.pages
            .map((p) => p.id == id ? p.withDetails(pencilMarks: next) : p)
            .toList(),
      ),
    );
  }

  void toggleFavorite(String bookId) {
    final ids = [...library.style.favoriteBookIds];
    ids.contains(bookId) ? ids.remove(bookId) : ids.add(bookId);
    setStyle(library.style.copy(favoriteBookIds: ids));
  }

  void retrySave() => _publish(library);

  /// Commit a mounted draft on first input, or an explicit page-add request.
  /// Retain its IDs so a live editor/IME composition stays mounted.
  void saveDraft(
    WritingPage page, {
    String source = '',
    String? title,
    List<RegisteredOriginal> originals = const [],
    String? bookId,
    bool keepBlank = false,
    bool keepWithoutBook = false,
    bool fromEditor = false,
  }) {
    if (library.pages.any((p) => p.id == page.id)) {
      editPage(
        page.id,
        page.text,
        page.base,
        page.extent,
        page.scroll,
        fromEditor: fromEditor,
      );
      return;
    }
    if (page.text.isEmpty && source.isEmpty && !keepBlank) return;
    if (bookId != null &&
        !library.visibleBooks.any((book) => book.id == bookId)) {
      bookId = null;
      keepWithoutBook = true;
    }
    final record = WritingRecord(
      id: page.recordId,
      title: title ?? '필사 ${library.records.length + 1}',
      source: source,
      originals: originals,
      bookId: bookId,
      keepWithoutBook: bookId == null && keepWithoutBook,
    );
    final next = _touchBooks(
      library.copy(
        records: [...library.records, record],
        pages: [
          ...library.pages,
          page.withDetails(writtenOn: page.writtenOn ?? _today()),
        ],
        activePageId: page.id,
        writing: true,
      ),
      [bookId],
    );
    _publish(
      fromEditor ? _rememberFirstTranscription(next, page) : next,
      positionChanged: true,
    );
  }

  Book addBook(String title, String author) {
    final book = Book(
      id: _id(),
      title: title.trim(),
      author: author.trim(),
      modifiedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _publish(library.copy(books: [...library.books, book]));
    return book;
  }

  void createBook(String title, String author) {
    final book = Book(id: _id(), title: title.trim(), author: author.trim());
    _createRecord(book.id, library.copy(books: [...library.books, book]));
  }

  void createRecord([String? bookId]) => _createRecord(bookId, library);
  void _createRecord(String? bookId, Library source) {
    if (bookId != null &&
        !source.visibleBooks.any((book) => book.id == bookId)) {
      return;
    }
    final number = source.records.where((r) => r.bookId == bookId).length + 1;
    final record = WritingRecord(
      id: _id(),
      bookId: bookId,
      title: '필사 $number',
    );
    final page = WritingPage(
      id: _id(),
      recordId: record.id,
      number: 1,
      writtenOn: _today(),
    );
    _publish(
      _touchBooks(
        source.copy(
          records: [...source.records, record],
          pages: [...source.pages, page],
          activePageId: page.id,
          writing: true,
        ),
        [bookId],
      ),
      positionChanged: true,
    );
  }

  Library _rememberFirstTranscription(Library next, WritingPage edited) {
    if (composing ||
        next.firstTranscriptionPageId != null ||
        edited.text.trim().isEmpty) {
      return next;
    }
    bool wroteTranscription(WritingPage page) {
      if ((page.guidedOriginalId == null && page.passages.isEmpty) ||
          page.text.trim().isEmpty) {
        return false;
      }
      final record = next.records
          .where((record) => record.id == page.recordId)
          .firstOrNull;
      final links = pageOriginals(
        page,
        originalsFor(
          next,
          bookId: record?.bookId,
          recordId: page.recordId,
          preferredOriginalId: page.guidedOriginalId,
        ),
      );
      for (final link in links) {
        final source = passageOriginal(link);
        if (!link.referenceOnly &&
            source?.canTranscribe == true &&
            !source!.usesPhotoGuide &&
            page.text
                .substring(
                  link.start,
                  passageEnd(links, link, page.text.length),
                )
                .trim()
                .isNotEmpty) {
          return true;
        }
      }
      return false;
    }

    if (!wroteTranscription(edited)) return next;
    // Old libraries lack the marker. Use their first surviving guided page in
    // library order, without deriving a date from the current edit.
    final first =
        library.pages.where(wroteTranscription).firstOrNull ??
        library.trashedPages.where(wroteTranscription).firstOrNull;
    return next.copy(firstTranscriptionPageId: first?.id ?? edited.id);
  }

  void editPage(
    String id,
    String text,
    int base,
    int extent,
    double scroll, {
    bool fromEditor = false,
    WritingInk? ink,
    RegisteredOriginal? initialOriginal,
    HandwritingSample? handwriting,
  }) {
    final old = library.pages.firstWhere((p) => p.id == id);
    final initial =
        initialOriginal != null && old.text.isEmpty && text.isNotEmpty
        ? attachedPage(old, initialOriginal)
        : old;
    final unchanged =
        handwriting == null &&
        old.text == text &&
        old.base == base &&
        old.extent == extent &&
        old.scroll == scroll;
    final page = unchanged
        ? old
        : initial.edited(
            ink: ink ?? library.inkForRecord(old.recordId),
            text: text,
            base: base,
            extent: extent,
            scroll: scroll,
          );
    final updatedPage = handwriting == null
        ? page
        : page.withDetails(handwriting: [...page.handwriting, handwriting]);
    var next = unchanged
        ? library
        : library.copy(
            pages: library.pages
                .map((p) => p.id == id ? updatedPage : p)
                .toList(),
          );
    if (fromEditor) next = _rememberFirstTranscription(next, updatedPage);
    if (old.text != text || handwriting != null) {
      if (page.writtenOn == null) {
        next = next.copy(
          pages: next.pages
              .map((p) => p.id == id ? p.withDetails(writtenOn: _today()) : p)
              .toList(),
        );
      }
      next = _touchBooks(next, [library.bookForRecord(old.recordId)?.id]);
    }
    if (identical(next, library)) return;
    _publish(
      next,
      positionChanged: !unchanged && id == library.activePageId,
      positionOnly:
          handwriting == null &&
          old.text == text &&
          !unchanged &&
          next.firstTranscriptionPageId == library.firstTranscriptionPageId,
    );
  }

  Future<bool> saveNoteSchedules(List<NoteSchedule> entries) async {
    if (composing || entries.isEmpty) return false;
    await settled;
    if (_disposed || composing) return false;
    final pageIds = library.pages.map((page) => page.id).toSet();
    if (entries.any(
      (entry) => !entry.isValid || !pageIds.contains(entry.pageId),
    )) {
      return false;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = {
      for (final entry in library.noteSchedules) entry.id: entry,
    };
    for (final entry in entries) {
      final previous = updated[entry.id];
      if (previous == null &&
          !entry.deleted &&
          updated.values.any(
            (saved) => !saved.deleted && saved.sameAppointment(entry),
          )) {
        continue;
      }
      final saved = entry.edited(
        title: entry.title,
        date: entry.date,
        minute: entry.minute,
        endDate: entry.endDate,
        weekly: entry.weekly,
        yearly: entry.yearly,
        kind: entry.kind,
        deleted: entry.deleted,
        modifiedAt: previous != null && previous.modifiedAt >= now
            ? previous.modifiedAt + 1
            : now,
      );
      updated[entry.id] = saved;
      if (entry.deleted && previous != null && !previous.deleted) {
        // A confirmed appointment may have been edited to match a newer
        // sentence on the same page. Remember that candidate's dismissal too.
        final page = library.pages.firstWhere((p) => p.id == entry.pageId);
        for (final candidate in discoverPageNoteSchedules(library, page)) {
          if (previous.sameAppointment(candidate) &&
              !updated.containsKey(candidate.id)) {
            updated[candidate.id] = NoteSchedule(
              id: candidate.id,
              pageId: candidate.pageId,
              title: '',
              date: '',
              deleted: true,
              modifiedAt: saved.modifiedAt,
            );
          }
        }
      }
    }
    return _saveBeforePublishing(
      library.copy(noteSchedules: updated.values.toList()),
      error: '일정을 저장하지 못했어요. 다시 시도해 주세요.',
    );
  }

  void showShelf() =>
      _publish(library.copy(writing: false), positionChanged: true);
  void openPage(String id) => _publish(
    library.copy(activePageId: id, writing: true),
    positionChanged: true,
  );
  WritingPage? resumePageForBook(String id) {
    final recordIds = library.records
        .where((record) => record.bookId == id)
        .map((record) => record.id)
        .toSet();
    final savedId =
        library.bookPositions[id] ??
        (library.activeRecord?.bookId == id ? library.activePageId : null);
    final lastPages = <String, WritingPage>{};
    for (final page in library.pages) {
      if (!recordIds.contains(page.recordId)) continue;
      if (page.id == savedId) return page;
      final last = lastPages[page.recordId];
      if (last == null || page.number > last.number) {
        lastPages[page.recordId] = page;
      }
    }
    return recordIds
        .toList()
        .reversed
        .map((id) => lastPages[id])
        .nonNulls
        .firstOrNull;
  }

  void openBook(String id) {
    final page = resumePageForBook(id);
    if (page == null) {
      createRecord(id);
    } else {
      openPage(page.id);
    }
  }

  bool setOriginalSlip(String pageId, RegisteredOriginal? original) {
    if (_disposed || composing || saveError != null) return false;
    final page = library.pages.where((item) => item.id == pageId).firstOrNull;
    if (page == null) return false;
    final slip = original == null
        ? null
        : original.exerciseParts.isNotEmpty
        ? originalSnapshot(original, useLegacyRange: true)
        : RegisteredOriginal(
            original.id,
            original.text.substring(
              original.writingRange?.start ?? 0,
              original.writingRange?.end,
            ),
            citation: original.citation,
            photoId: original.photoId,
            photoRegion: originalPhotoPreviewRegion(original),
          );
    if (slip != null && !RegisteredOriginal.validList([slip])) return false;
    _publish(
      library.copy(
        pages: [
          for (final item in library.pages)
            if (item.id == pageId)
              item.withDetails(
                originalSlip: slip,
                clearOriginalSlip: slip == null,
              )
            else
              item,
        ],
      ),
    );
    return true;
  }

  String _linkId() => 'link-${DateTime.now().microsecondsSinceEpoch}-${_id()}';

  void guidePage(String pageId, RegisteredOriginal original) {
    attachOriginal(pageId, original);
  }

  List<RegisteredOriginal> _originalsForPage(WritingPage page) {
    final record = library.records
        .where((r) => r.id == page.recordId)
        .firstOrNull;
    return originalsFor(
      library,
      bookId: record?.bookId,
      recordId: page.recordId,
    );
  }

  List<PagePassage> _insertPassage(WritingPage page, PagePassage inserted) {
    final passages = [
      for (final p in pageOriginals(page, _originalsForPage(page)))
        p.copy(attached: true),
    ];
    if (inserted.start < page.text.length &&
        !passages.any((p) => p.following && p.start == inserted.start)) {
      passages.add(resumeAfterInsertion(page, passages, _linkId()));
    }
    passages.add(inserted);
    final ordered = passages.indexed.toList()
      ..sort((a, b) {
        final start = a.$2.start.compareTo(b.$2.start);
        if (start != 0) return start;
        if (a.$2.following != b.$2.following) return a.$2.following ? 1 : -1;
        return a.$1.compareTo(b.$1);
      });
    return ordered.map((p) => p.$2).toList();
  }

  WritingPage attachedPage(WritingPage page, RegisteredOriginal original) {
    // Previously stored multi-source pages remain intact; new work uses a new page.
    if (pageOriginals(
      page,
      _originalsForPage(page),
    ).any((p) => passageOriginal(p) != null)) {
      return page;
    }
    final snapshot = originalSnapshot(original);
    return page
        .rememberOriginalCitation(original.citation)
        .withDetails(
          passages: _insertPassage(
            page,
            PagePassage(
              id: _linkId(),
              start: page.extent.clamp(0, page.text.length),
              source: snapshot.text,
              citation: snapshot.citation,
              attached: true,
              original: RegisteredOriginal.validList([snapshot])
                  ? snapshot
                  : null,
            ),
          ),
          guidedOriginalId: original.id,
          referenceOnly: page.text.isNotEmpty,
          clearOriginalSlip: true,
        );
  }

  bool attachOriginal(String pageId, RegisteredOriginal original) {
    if (_disposed || composing || saveError != null) return false;
    final page = library.pages.where((p) => p.id == pageId).firstOrNull;
    if (page == null) return false;
    final originals = _originalsForPage(page);
    final linked = pageOriginals(
      page,
      originals,
    ).any((p) => passageOriginal(p) != null);
    if (linked) return pageUsesOriginal(page, originals, original);
    _publish(
      library.copy(
        pages: [
          for (final p in library.pages)
            if (p.id == pageId) attachedPage(p, original) else p,
        ],
      ),
    );
    return true;
  }

  void detachOriginal(String pageId, String passageId) {
    if (_disposed || composing || saveError != null) return;
    final page = library.pages.where((p) => p.id == pageId).firstOrNull;
    if (page == null) return;
    final passages = pageOriginals(page, _originalsForPage(page));
    _publish(
      library.copy(
        pages: [
          for (final p in library.pages)
            if (p.id == pageId)
              p.withDetails(
                passages: [
                  for (final link in passages)
                    if (link.id == passageId)
                      PagePassage(
                        id: link.id,
                        start: link.start,
                        attached: true,
                        following: link.following,
                      )
                    else
                      link.copy(attached: true),
                ],
                clearGuide: true,
                clearOriginalSlip: true,
              )
            else
              p,
        ],
      ),
    );
  }

  void writeWithoutOriginal(String pageId) {
    if (_disposed || composing || saveError != null) return;
    final page = library.pages.where((p) => p.id == pageId).firstOrNull;
    if (page == null) return;
    final passages = _insertPassage(
      page,
      PagePassage(
        id: _linkId(),
        start: page.extent.clamp(0, page.text.length),
        attached: true,
      ),
    );
    _publish(
      library.copy(
        pages: [
          for (final p in library.pages)
            if (p.id == pageId)
              p.withDetails(
                passages: passages,
                clearGuide: true,
                clearOriginalSlip: true,
              )
            else
              p,
        ],
      ),
    );
  }

  PagePassage? _continuePageOriginal(WritingPage previous) {
    final end = previous.text.length;
    final active = passageAt(
      pageOriginals(previous, _originalsForPage(previous)),
      end,
    );
    if (active == null || active.referenceOnly) return null;
    final original = passageOriginal(active);
    if (original == null || !original.canTranscribe) return null;
    final start = active.comparisonStartAt(end);
    final comparison = TranscriptionComparison(
      original,
      sourceOffset: start.source,
    );
    final written = previous.text.substring(start.writing, end);
    if (comparison.progressFor(written).complete ||
        comparison.remainderFor(written).trim().isEmpty) {
      return null;
    }
    return PagePassage(
      id: _linkId(),
      start: 0,
      source: original.text,
      citation: original.citation,
      sourceOffset: start.source + comparison.sourceOffsetFor(written),
      continued: true,
      attached: true,
      original: RegisteredOriginal.validList([original]) ? original : null,
    );
  }

  void addPage({
    String? recordId,
    bool continueOriginal = false,
    String? guidedOriginalId,
    String? originalCitation,
  }) {
    final record = recordId == null
        ? library.activeRecord
        : library.records.where((item) => item.id == recordId).firstOrNull;
    if (record == null || library.bookForRecord(record.id)?.isTrashed == true) {
      return;
    }
    final previous = library.activePage;
    // Adding a page keeps the writing, but sources belong to their own page.
    final chosen = guidedOriginalId == null || previous == null
        ? null
        : _originalsForPage(
            previous,
          ).where((o) => o.id == guidedOriginalId).firstOrNull;
    final snapshot = chosen == null ? null : originalSnapshot(chosen);
    final selectedLink = snapshot == null
        ? null
        : PagePassage(
            id: _linkId(),
            start: 0,
            source: snapshot.text,
            citation: snapshot.citation,
            attached: true,
            original: RegisteredOriginal.validList([snapshot])
                ? snapshot
                : null,
          );
    final link =
        selectedLink ??
        (continueOriginal && previous?.recordId == record.id
            ? _continuePageOriginal(previous!)
            : null);
    final page = WritingPage(
      id: _id(),
      recordId: record.id,
      passages: link == null ? const [] : [link],
      guidedOriginalId: guidedOriginalId,
      writtenOn: _today(),
      number:
          [...library.pages, ...library.trashedPages]
              .where((p) => p.recordId == record.id)
              .fold<int>(0, (max, p) => p.number > max ? p.number : max) +
          1,
    ).rememberOriginalCitation(originalCitation ?? '');
    _publish(
      _touchBooks(
        library.copy(
          pages: [...library.pages, page],
          activePageId: page.id,
          writing: true,
        ),
        [record.bookId],
      ),
      positionChanged: true,
    );
  }

  static const _trashSaveError = '휴지통 변경을 저장하지 못했어요. 다시 시도해 주세요.';

  Future<bool> trashBook(String id) async {
    await settled;
    if (!_canChangeTrash) return false;
    final book = library.visibleBooks
        .where((book) => book.id == id)
        .firstOrNull;
    if (book == null) return false;
    var next = library
        .copy(
          books: [
            for (final item in library.books)
              if (item.id == id) item.copy(trashedPageIds: const []) else item,
          ],
        )
        .reconcileBookTrash();
    final activeChanged = next.activePageId != library.activePageId;
    if (activeChanged) {
      next = next.copy(sync: next.sync.copy(positionDirty: true));
    }
    return _saveBeforePublishing(
      next,
      error: _trashSaveError,
      activeChanged: activeChanged,
    );
  }

  Future<bool> restoreBook(String id) async {
    await settled;
    if (!_canChangeTrash) return false;
    final book = library.trashedBooks
        .where((item) => item.id == id)
        .firstOrNull;
    if (book == null) return false;
    final restoredIds = book.trashedPageIds!.toSet();
    final records = library.records
        .where((record) => record.bookId == id)
        .map((record) => record.id)
        .toSet();
    final restored = library.trashedPages
        .where(
          (page) =>
              restoredIds.contains(page.id) && records.contains(page.recordId),
        )
        .toList();
    final ids = restored.map((page) => page.id).toSet();
    return _saveBeforePublishing(
      library.copy(
        books: [
          for (final item in library.books)
            if (item.id == id) item.copy(restoreFromTrash: true) else item,
        ],
        pages: [...library.pages, ...restored],
        trashedPages: library.trashedPages
            .where((page) => !ids.contains(page.id))
            .toList(),
      ),
      error: _trashSaveError,
    );
  }

  /// Keep the paper on screen until the store has committed the move.
  Future<bool> trashPage(WritingPage expected) async {
    await settled;
    if (!_canChangeTrash) return false;
    final target = library.pages
        .where((page) => page.id == expected.id)
        .firstOrNull;
    if (target == null ||
        target.text != expected.text ||
        target.recordId != expected.recordId) {
      return false;
    }
    final record = library.records.firstWhere(
      (record) => record.id == target.recordId,
    );
    final volume = library.volumePages(
      bookId: record.bookId,
      recordId: record.id,
    );
    final index = volume.indexWhere((page) => page.id == target.id);
    final neighbor = index + 1 < volume.length
        ? volume[index + 1]
        : index > 0
        ? volume[index - 1]
        : null;
    final activeChanged = library.activePageId == target.id;
    final clearedActive = activeChanged && neighbor == null;
    final positions = {...library.bookPositions};
    if (record.bookId case final bookId? when positions[bookId] == target.id) {
      if (neighbor == null) {
        positions.remove(bookId);
      } else {
        positions[bookId] = neighbor.id;
      }
    }
    final next = library
        .copy(
          pages: library.pages.where((page) => page.id != target.id).toList(),
          trashedPages: [target, ...library.trashedPages],
          activePageId: activeChanged ? neighbor?.id : null,
          clearActive: clearedActive,
          writing: clearedActive ? false : null,
          bookPositions: positions,
          sync: activeChanged
              ? library.sync.copy(positionDirty: true)
              : library.sync,
        )
        .rememberActiveBookPosition();

    return _saveBeforePublishing(
      next,
      error: _trashSaveError,
      activeChanged: activeChanged,
    );
  }

  bool get _canChangeTrash =>
      !_disposed &&
      !composing &&
      !editorFocused &&
      (saveError == null || saveError == _trashSaveError);

  Future<bool> changeTrashedPage(String id, {required bool restore}) async {
    await settled;
    if (!_canChangeTrash) return false;
    final page = library.trashedPages
        .where((page) => page.id == id)
        .firstOrNull;
    if (page == null) return false;
    if (library.bookForRecord(page.recordId)?.isTrashed == true) return false;
    final next = library.copy(
      pages: restore ? [...library.pages, page] : null,
      trashedPages: library.trashedPages
          .where((page) => page.id != id)
          .toList(),
      purgedPageIds: restore ? null : [...library.purgedPageIds, id],
    );
    return _saveBeforePublishing(next, error: _trashSaveError);
  }

  static const _originalPositionError = '필사 위치를 저장하지 못했어요.';

  Future<bool> saveOriginalPosition({
    required String pageId,
    required String passageId,
    required RegisteredOriginal original,
    required int offset,
  }) async {
    await settled;
    if (_disposed ||
        composing ||
        editorFocused ||
        (saveError != null && saveError != _originalPositionError)) {
      return false;
    }
    final page = library.activePage;
    if (page == null || page.id != pageId) return false;
    final links = pageOriginals(page, [original]);
    final link = passageAt(links, page.extent);
    if (link == null || link.id != passageId || link.referenceOnly) {
      return false;
    }
    final copy = passageOriginal(link);
    if (copy == null) return false;
    final readingStart = originalGuideStart(copy, original);
    if (readingStart == null) return false;
    final source = offset - readingStart;
    if (source < 0 || source >= copy.text.trimLeft().length) return false;
    final updated = page.withDetails(
      passages: [
        for (final entry in page.passages)
          if (entry.id == link.id)
            entry.copy(resume: (writing: page.extent, source: source))
          else
            entry,
        if (!page.passages.any((entry) => entry.id == link.id))
          link.copy(resume: (writing: page.extent, source: source)),
      ],
    );
    return _saveBeforePublishing(
      library.copy(
        pages: [
          for (final item in library.pages)
            if (item.id == pageId) updated else item,
        ],
      ),
      error: _originalPositionError,
    );
  }

  Future<bool> _saveBeforePublishing(
    Library next, {
    required String? error,
    bool activeChanged = false,
  }) async {
    next = _placeNewWritingBooks(next);
    next = _preserveShelfBeforeBookChange(next);
    _pendingPositionWrite = null;
    final revision = ++_revision;
    var committed = false;
    saving = true;
    _tail = _tail.then((_) async {
      try {
        if (revision != _revision) return;
        await store.save(next);
        // A newer publish queues its own snapshot and supersedes this one.
        if (revision != _revision) return;
        library = next;
        saveError = null;
        localGeneration++;
        if (activeChanged) positionGeneration++;
        committed = true;
      } catch (_) {
        if (revision == _revision) {
          saveError = error;
        }
      } finally {
        if (revision == _revision) saving = false;
        if (!_disposed) notifyListeners();
      }
    });
    notifyListeners();
    await settled;
    return committed;
  }

  Future<bool> movePageToBook(WritingPage expected, String bookId) =>
      _movePage(expected, bookId);

  Future<bool> movePageToNewBook(
    WritingPage expected,
    String title,
    String author,
  ) {
    final book = Book(id: _id(), title: title.trim(), author: author.trim());
    return _movePage(expected, book.id, newBook: book);
  }

  Future<bool> _movePage(
    WritingPage expected,
    String bookId, {
    Book? newBook,
  }) async {
    await settled;
    if (_disposed || composing || editorFocused || saveError != null) {
      return false;
    }
    final target = library.pages.where((p) => p.id == expected.id).firstOrNull;
    final destination =
        newBook ??
        library.visibleBooks.where((b) => b.id == bookId).firstOrNull;
    if (target == null ||
        target.recordId != expected.recordId ||
        target.text != expected.text ||
        destination == null) {
      return false;
    }
    final record = library.records.firstWhere((r) => r.id == target.recordId);
    if (record.bookId == bookId) return false;
    final origin = library.bookForRecord(record.id);
    final split = [
      ...library.pages,
      ...library.trashedPages,
    ].any((p) => p.recordId == record.id && p.id != target.id);

    // A page may still reference an original registered with its old book.
    final originals = originalsFor(
      library,
      bookId: origin?.id,
      recordId: record.id,
      preferredOriginalId: target.guidedOriginalId,
    );
    final linkedIds = {
      target.guidedOriginalId,
      target.originalSlip?.id,
      for (final passage in target.passages) passage.original?.id,
    };
    final carried = <String, RegisteredOriginal>{
      if (!split)
        for (final original in record.originals) original.id: original,
      for (final original in originals)
        if (linkedIds.contains(original.id)) original.id: original,
    };
    final movedRecord = split
        ? WritingRecord(
            id: _id(),
            bookId: bookId,
            title: record.title,
            titleIsManual: record.titleIsManual,
            source: record.source,
            sourceParagraph: record.sourceParagraph,
            originals: carried.values.toList(),
          )
        : record.copy(
            bookId: bookId,
            keepWithoutBook: false,
            originals: carried.values.toList(),
          );
    final moved = target
        .rememberInk(styleFor(origin).ink)
        .withDetails(
          recordId: movedRecord.id,
          number: split ? 1 : target.number,
          passages: pageOriginals(target, originals),
        );

    final positions = {...library.bookPositions};
    if (origin != null && positions[origin.id] == target.id) {
      final volume = library.volumePages(bookId: origin.id);
      final index = volume.indexWhere((p) => p.id == target.id);
      final neighbor = index + 1 < volume.length
          ? volume[index + 1]
          : index > 0
          ? volume[index - 1]
          : null;
      if (neighbor == null) {
        positions.remove(origin.id);
      } else {
        positions[origin.id] = neighbor.id;
      }
    }
    positions[bookId] = moved.id;
    final next = library.copy(
      books: newBook == null ? library.books : [...library.books, newBook],
      records: [
        for (final existing in library.records)
          if (!split && existing.id == record.id) movedRecord else existing,
        if (split) movedRecord,
      ],
      pages: [
        for (final page in library.pages)
          if (page.id == target.id) moved else page,
      ],
      originalRemovals: [
        ...library.originalRemovals,
        if (split)
          for (final removal in library.originalRemovals)
            if (!removal.book && removal.ownerId == record.id)
              (
                ownerId: movedRecord.id,
                originalId: removal.originalId,
                book: false,
              ),
      ],
      activePageId: moved.id,
      writing: true,
      bookPositions: positions,
      sync: library.sync.copy(positionDirty: true),
    );
    return _saveBeforePublishing(
      _touchBooks(next, [origin?.id, bookId]),
      error: null,
      activeChanged: true,
    );
  }

  void bindRecord(String recordId, String bookId) {
    if (!library.visibleBooks.any((book) => book.id == bookId)) return;
    _bindRecord(recordId, bookId);
  }

  void bindRecordToNewBook(String recordId, String title, String author) {
    final book = Book(id: _id(), title: title.trim(), author: author.trim());
    _bindRecord(recordId, book.id, newBook: book);
  }

  Future<bool> saveFirstBookForRecord(
    String recordId,
    String title,
    int coverIndex,
  ) async {
    await settled;
    final record = library.activeRecord;
    if (_disposed ||
        composing ||
        editorFocused ||
        saving ||
        saveError != null ||
        library.visibleBooks.isNotEmpty ||
        record?.id != recordId ||
        record?.bookId != null ||
        title.trim().isEmpty ||
        coverIndex < 0 ||
        coverIndex >= 3) {
      return false;
    }
    final book = Book(
      id: _id(),
      title: title.trim(),
      coverIndex: coverIndex,
      modifiedAt: DateTime.now().millisecondsSinceEpoch,
    );
    final next = _libraryWithBoundRecord(
      recordId,
      book.id,
      newBook: book,
    ).rememberActiveBookPosition();
    return _saveBeforePublishing(next, error: null, activeChanged: true);
  }

  void _bindRecord(String recordId, String bookId, {Book? newBook}) {
    if (!library.records.any((record) => record.id == recordId)) return;
    _publish(_libraryWithBoundRecord(recordId, bookId, newBook: newBook));
  }

  Library _libraryWithBoundRecord(
    String recordId,
    String bookId, {
    Book? newBook,
  }) {
    final origin = library.bookForRecord(recordId);
    final target =
        newBook ??
        library.visibleBooks.where((book) => book.id == bookId).firstOrNull;
    final next = styleFor(origin).ink == styleFor(target).ink
        ? library
        : library.rememberPageInk((_) => true, recordId: recordId);
    return next.copy(
      books: newBook == null ? library.books : [...library.books, newBook],
      records: library.records
          .map(
            (r) => r.id == recordId
                ? r.copy(bookId: bookId, keepWithoutBook: false)
                : r,
          )
          .toList(),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
