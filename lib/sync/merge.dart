import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../data/model.dart';
import '../data/original_removals.dart';

bool sameData(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);
String _hash(Object value) =>
    sha256.convert(utf8.encode(jsonEncode(value))).toString().substring(0, 32);
T _field<T>(T? base, T local, T remote) =>
    sameData(local, base) ? remote : local;
Json? _recordContent(WritingRecord? record) => record?.toJson()
  ?..remove('sourceParagraph')
  ..remove('originals')
  ..remove('thought');

// Renumbering or moving the caret does not conflict with an explicit delete.
Json _pageEdit(WritingPage page) => page.toJson()
  ..remove('number')
  ..remove('base')
  ..remove('extent')
  ..remove('scroll');

List<RegisteredOriginal> _mergeOriginals(
  List<RegisteredOriginal> base,
  List<RegisteredOriginal> local,
  List<RegisteredOriginal> remote,
) {
  final before = {for (final entry in base) entry.id: entry};
  final merged = {for (final entry in remote) entry.id: entry};
  for (final localEntry in local) {
    final remoteEntry = merged[localEntry.id];
    if (remoteEntry == null) {
      merged[localEntry.id] = localEntry;
      continue;
    }
    final previous = before[localEntry.id];
    final text = _field(previous?.text, localEntry.text, remoteEntry.text);
    final citation = _field(
      previous?.citation,
      localEntry.citation,
      remoteEntry.citation,
    );
    final entry = localEntry.edited(text, citation);
    final incoming = remoteEntry.edited(text, citation);
    final oldEntry = previous?.edited(text, citation);
    final left = entry.reflection;
    final right = incoming.reflection;
    final old = oldEntry?.reflection;
    final reflection = switch ((left, right)) {
      (null, _) => right,
      (_, null) => left,
      (final a?, _) when sameData(a.toJson(), old?.toJson()) => right,
      (_, final b?) when sameData(b.toJson(), old?.toJson()) => left,
      (final a?, final b?) when a.text == b.text => OriginalReflection(
        a.text,
        mark: a.mark ?? b.mark,
      ),
      (final a?, final b?) => _mergeReflections(a, b),
    };
    final range = switch ((entry.isFullPage, incoming.isFullPage)) {
      (false, _) => incoming.writingRange,
      (_, false) => entry.writingRange,
      _
          when sameData(
            entry.writingRange?.toJson(),
            oldEntry?.writingRange?.toJson(),
          ) =>
        incoming.writingRange,
      _ => entry.writingRange,
    };
    final photoId = incoming.photoId ?? entry.photoId;
    final photoRegion = entry.photoId == incoming.photoId
        ? _field(previous?.photoRegion, entry.photoRegion, incoming.photoRegion)
        : photoId == incoming.photoId
        ? incoming.photoRegion
        : entry.photoRegion;
    merged[entry.id] = entry.withDetails(
      registeredAt:
          previous?.registeredAt ?? entry.registeredAt ?? incoming.registeredAt,
      reflection: reflection,
      photoId: photoId,
      photoRegion: photoRegion,
      clearPhotoRegion: photoRegion == null,
      isFullPage: entry.isFullPage || incoming.isFullPage,
      writingRange: range,
      photoLines: incoming.photoLines.isEmpty
          ? entry.photoLines
          : incoming.photoLines,
      exerciseParts: _field(
        oldEntry?.exerciseParts,
        entry.exerciseParts,
        incoming.exerciseParts,
      ),
    );
  }
  return merged.values.toList();
}

OriginalReflection _mergeReflections(
  OriginalReflection left,
  OriginalReflection right,
) {
  bool contains(String whole, String part) =>
      '\n\n$whole\n\n'.contains('\n\n$part\n\n');
  if (contains(left.text, right.text)) return left;
  if (contains(right.text, left.text)) return right;
  final (first, second) = left.text.compareTo(right.text) <= 0
      ? (left, right)
      : (right, left);
  return OriginalReflection(
    '${first.text}\n\n${second.text}',
    mark: first.mark ?? second.mark,
  );
}

List<PencilMark> _mergeMarks(
  WritingPage? base,
  WritingPage local,
  WritingPage remote,
  String text,
) {
  final before = base == null
      ? <PencilMark>[]
      : PencilMark.afterEdit(base.text, text, base.pencilMarks);
  final left = PencilMark.afterEdit(local.text, text, local.pencilMarks);
  final right = PencilMark.afterEdit(remote.text, text, remote.pencilMarks);
  String key(PencilMark m) => '${m.start}:${m.end}';
  final all = {
    for (final m in [...before, ...left, ...right]) key(m): m,
  };
  return PencilMark.normalize(
    all.values.where(
      (m) => _field(
        before.any((v) => key(v) == key(m)),
        left.any((v) => key(v) == key(m)),
        right.any((v) => key(v) == key(m)),
      ),
    ),
  );
}

List<WritingInkRun> _mergeSameTextInk(
  WritingPage? base,
  WritingPage local,
  WritingPage remote,
) {
  if (local.inkRuns.isEmpty) return remote.inkRuns;
  if (remote.inkRuns.isEmpty) return local.inkRuns;
  return sameData(local.inkRuns, base?.inkRuns)
      ? remote.inkRuns
      : local.inkRuns;
}

List<PagePassage> _mergePassages(
  WritingPage? base,
  WritingPage local,
  WritingPage remote,
  String text,
) {
  Map<String, PagePassage> aligned(WritingPage page) => {
    for (final entry in PagePassage.afterEdit(page.text, text, page.passages))
      entry.id: entry,
  };
  final before = base == null ? <String, PagePassage>{} : aligned(base);
  final left = aligned(local);
  final right = aligned(remote);
  final merged = [
    for (final id in {
      ...before.keys,
      ...left.keys,
      ...right.keys,
    }.where((id) => left.containsKey(id) || right.containsKey(id)))
      if (left[id] == null)
        right[id]!
      else if (right[id] == null ||
          !sameData(left[id]!.toJson(), before[id]?.toJson()))
        left[id]!
      else
        right[id]!,
  ];
  final ordered = merged.indexed.toList()
    ..sort((a, b) {
      final start = a.$2.start.compareTo(b.$2.start);
      if (start != 0) return start;
      if (a.$2.following != b.$2.following) return a.$2.following ? 1 : -1;
      if (a.$2.id.startsWith('link-') && b.$2.id.startsWith('link-')) {
        return a.$2.id.compareTo(b.$2.id);
      }
      return a.$1.compareTo(b.$1);
    });
  return ordered.map((p) => p.$2).toList();
}

BookDetailChoice _mergeDetailChoice(
  BookDetailChoice base,
  BookDetailChoice local,
  BookDetailChoice remote,
) => BookDetailChoice(
  enabled: _field(base.enabled, local.enabled, remote.enabled),
  variant: _field(base.variant, local.variant, remote.variant),
  tone: _field(base.tone, local.tone, remote.tone),
  placement: _field(base.placement, local.placement, remote.placement),
);

Map<BookDetailKind, BookDetailChoice> _mergeDetailOverrides(
  Map<BookDetailKind, BookDetailChoice> base,
  Map<BookDetailKind, BookDetailChoice> local,
  Map<BookDetailKind, BookDetailChoice> remote,
  BookDetailsStyle defaults,
) {
  final result = <BookDetailKind, BookDetailChoice>{};
  for (final kind in {...base.keys, ...local.keys, ...remote.keys}) {
    final before = base[kind], left = local[kind], right = remote[kind];
    final choice = left == null || right == null
        ? (sameData(before?.toJson(), left?.toJson()) ? right : left)
        : _mergeDetailChoice(before ?? defaults.choice(kind), left, right);
    if (choice != null) result[kind] = choice;
  }
  return Map.unmodifiable(result);
}

BookWritingTools _mergeWritingTools(
  BookWritingTools base,
  BookWritingTools local,
  BookWritingTools remote,
) => BookWritingTools(
  pen: _field(base.pen, local.pen, remote.pen),
  color: _field(base.color, local.color, remote.color),
  typeface: _field(base.typeface, local.typeface, remote.typeface),
  fontSize: _field(base.fontSize, local.fontSize, remote.fontSize),
  guides: _field(base.guides, local.guides, remote.guides),
);

class MergeResult {
  const MergeResult(this.library, this.conflictCopies);
  final Library library;
  final int conflictCopies;
}

/// Three-way reconciliation keeps explicit page and original removals.
/// Conflicting prose is preserved as a separate, visible writing record.
MergeResult mergeLibraries(Library base, Library local, Library remote) {
  final originalRemovals = {
    ...base.originalRemovals,
    ...local.originalRemovals,
    ...remote.originalRemovals,
  };
  base = applyOriginalRemovals(base, originalRemovals);
  local = applyOriginalRemovals(local, originalRemovals);
  remote = applyOriginalRemovals(remote, originalRemovals);
  final books = <String, Book>{for (final b in remote.books) b.id: b};
  final baseBooks = {for (final b in base.books) b.id: b};
  for (final b in local.books) {
    final r = books[b.id], old = baseBooks[b.id];
    if (r != null && old != null) {
      books[b.id] = Book(
        id: b.id,
        title: _field(old.title, b.title, r.title),
        author: _field(old.author, b.author, r.author),
        owner: _field(old.owner, b.owner, r.owner),
        coverIndex: _field(old.coverIndex, b.coverIndex, r.coverIndex),
        paperIndex: _field(old.paperIndex, b.paperIndex, r.paperIndex),
        shelfPlacement: b.shelfPlacement == old.shelfPlacement
            ? r.shelfPlacement
            : b.shelfPlacement,
        detailOverrides: _mergeDetailOverrides(
          old.detailOverrides,
          b.detailOverrides,
          r.detailOverrides,
          base.style.bookDetails,
        ),
        writingTools: _mergeWritingTools(
          old.writingTools,
          b.writingTools,
          r.writingTools,
        ),
        originals: _mergeOriginals(old.originals, b.originals, r.originals),
        modifiedAt: b.modifiedAt > r.modifiedAt ? b.modifiedAt : r.modifiedAt,
        trashedPageIds: b.isTrashed && r.isTrashed
            ? [
                ...{...b.trashedPageIds!, ...r.trashedPageIds!},
              ]
            : _field(old.trashedPageIds, b.trashedPageIds, r.trashedPageIds),
      );
    } else if (r == null ||
        old == null ||
        !sameData(b.toJson(), old.toJson())) {
      books[b.id] = r == null
          ? b
          : b.copy(
              trashedPageIds: b.isTrashed || r.isTrashed
                  ? [
                      ...{...?b.trashedPageIds, ...?r.trashedPageIds},
                    ]
                  : null,
              modifiedAt: b.modifiedAt > r.modifiedAt
                  ? b.modifiedAt
                  : r.modifiedAt,
              shelfPlacement: b.shelfPlacement ?? r.shelfPlacement,
              detailOverrides: _mergeDetailOverrides(
                const {},
                b.detailOverrides,
                r.detailOverrides,
                base.style.bookDetails,
              ),
              writingTools: _mergeWritingTools(
                const BookWritingTools(),
                b.writingTools,
                r.writingTools,
              ),
              originals: _mergeOriginals(
                old?.originals ?? const [],
                b.originals,
                r.originals,
              ),
            );
    }
  }
  final records = <String, WritingRecord>{
    for (final r in remote.records) r.id: r,
  };
  final baseRecords = {for (final r in base.records) r.id: r};
  final pages = <String, WritingPage>{for (final p in remote.pages) p.id: p};
  final basePages = {for (final p in base.pages) p.id: p};
  final localRecordIds = local.records.map((r) => r.id).toSet();
  var copies = 0;

  void keepRemote(
    WritingRecord r,
    List<WritingPage> sourcePages,
    String suffix,
  ) {
    final signature = _hash([
      _recordContent(r),
      if (r.thought.isNotEmpty) r.thought,
      sourcePages
          .map(
            (p) => {
              'id': p.id,
              'number': p.number,
              'text': p.text,
              'pencilMarks': p.pencilMarks.map((m) => m.toJson()).toList(),
              if (p.inkRuns.isNotEmpty)
                'inkRuns': p.inkRuns.map((run) => run.toJson()).toList(),
              'writtenOn': p.writtenOn,
              if (p.guidedOriginalId != null)
                'guidedOriginalId': p.guidedOriginalId,
              if (p.referenceOnly) 'referenceOnly': true,
              if (p.originalSlip != null)
                'originalSlip': p.originalSlip!.toJson(),
              if (p.handwriting.isNotEmpty)
                'handwriting': p.handwriting
                    .map((sample) => sample.toJson())
                    .toList(),
              if (p.notebookPhoto != null)
                'notebookPhoto': p.notebookPhoto!.toJson(),
              if (p.originalCitations.isNotEmpty)
                'originalCitations': p.originalCitations,
              if (p.passages.isNotEmpty)
                'passages': p.passages.map((entry) => entry.toJson()).toList(),
            },
          )
          .toList(),
    ]);
    final id = 'conflict-$signature';
    if (records.containsKey(id) || localRecordIds.contains(id)) {
      return;
    }
    records[id] = WritingRecord(
      id: id,
      bookId: r.bookId,
      title: '${r.title} · 충돌 보관$suffix',
      source: r.source,
      sourceParagraph: r.sourceParagraph,
      originals: r.originals,
      thought: r.thought,
      keepWithoutBook: r.keepWithoutBook,
    );
    for (var i = 0; i < sourcePages.length; i++) {
      final original = sourcePages[i];
      final p = original.rememberInk(remote.inkForRecord(original.recordId));
      final pageId = '$id-${i + 1}';
      pages[pageId] = WritingPage(
        id: pageId,
        recordId: id,
        number: i + 1,
        text: p.text,
        base: p.base,
        extent: p.extent,
        scroll: p.scroll,
        writtenOn: p.writtenOn,
        pencilMarks: p.pencilMarks,
        inkRuns: p.inkRuns,
        passages: p.passages,
        guidedOriginalId: p.guidedOriginalId,
        referenceOnly: p.referenceOnly,
        originalCitations: p.originalCitations,
        originalSlip: p.originalSlip,
        notebookPhoto: p.notebookPhoto,
        handwriting: p.handwriting,
      );
    }
    copies++;
  }

  for (final l in local.records) {
    final r = records[l.id], b = baseRecords[l.id];
    if (r == null) {
      records[l.id] = l;
      continue;
    }
    final localChanged = !sameData(_recordContent(l), _recordContent(b));
    final recordConflict =
        !sameData(_recordContent(l), _recordContent(r)) &&
        localChanged &&
        !sameData(_recordContent(r), _recordContent(b));
    final previousThought = b?.thought ?? '';
    final thoughtConflict =
        l.thought != r.thought &&
        l.thought != previousThought &&
        r.thought != previousThought;
    if (recordConflict || thoughtConflict) {
      keepRemote(r, remote.pages.where((p) => p.recordId == r.id).toList(), '');
    }
    final winner = localChanged ? l : r;
    records[l.id] = WritingRecord(
      id: winner.id,
      bookId: winner.bookId,
      title: winner.title,
      titleIsManual: winner.titleIsManual,
      keepWithoutBook:
          winner.bookId == null && (l.keepWithoutBook || r.keepWithoutBook),
      source: winner.source,
      thought: _field(previousThought, l.thought, r.thought),
      originals: _mergeOriginals(
        b?.originals ?? const [],
        l.originals,
        r.originals,
      ),
      sourceParagraph: l.source == r.source
          ? _field(
              b?.source == winner.source ? b?.sourceParagraph : null,
              l.sourceParagraph,
              r.sourceParagraph,
            )
          : winner.sourceParagraph,
    );
  }

  final purgedPageIds = {
    ...local.purgedPageIds,
    ...remote.purgedPageIds,
  }.toList()..sort();
  final purged = purgedPageIds.toSet();
  final localTrash = {for (final page in local.trashedPages) page.id: page};
  final remoteTrash = {for (final page in remote.trashedPages) page.id: page};
  final baseTrash = {for (final page in base.trashedPages) page.id: page};
  final localPageIds = local.pages.map((page) => page.id).toSet();
  for (final r in remote.pages) {
    final b =
        basePages[r.id] ??
        (baseTrash.containsKey(r.id) ? null : localTrash[r.id]);
    if (b != null &&
        !localPageIds.contains(r.id) &&
        sameData(_pageEdit(r), _pageEdit(b))) {
      pages.remove(r.id);
    }
  }

  for (final l in local.pages) {
    final r = pages[l.id], b = basePages[l.id];
    if (r == null) {
      final previous =
          b ?? (baseTrash.containsKey(l.id) ? null : remoteTrash[l.id]);
      if (previous == null || !sameData(_pageEdit(l), _pageEdit(previous))) {
        pages[l.id] = l;
      }
      continue;
    }
    // A notebook move is independent of the device that edited text or caret.
    final movedRecord = l.recordId == r.recordId
        ? null
        : _field(b?.recordId, l.recordId, r.recordId);
    final movedNumber = movedRecord == null
        ? null
        : movedRecord == l.recordId
        ? l.number
        : r.number;
    final guide = _field(
      b?.guidedOriginalId,
      l.guidedOriginalId,
      r.guidedOriginalId,
    );
    final slip = _field(b?.originalSlip, l.originalSlip, r.originalSlip);
    // Imported photographs are immutable page contents. Older clients may
    // omit the optional field when editing text, so absence is not deletion.
    final notebookPhoto = l.notebookPhoto ?? r.notebookPhoto;
    final handwriting = {
      for (final sample in [...l.handwriting, ...r.handwriting])
        sample.id: sample,
    }.values.toList();
    final referenceOnly = l.guidedOriginalId == guide
        ? l.referenceOnly
        : r.referenceOnly;
    final citations = {...l.originalCitations, ...r.originalCitations}.toList();
    if (l.text == r.text) {
      final useRemotePosition =
          b != null &&
          l.base == b.base &&
          l.extent == b.extent &&
          l.scroll == b.scroll;
      // Annotation changes are independent of caret/scroll changes.
      pages[l.id] = (useRemotePosition ? r : l).withDetails(
        recordId: movedRecord,
        number: movedNumber,
        writtenOn: b?.writtenOn ?? l.writtenOn ?? r.writtenOn,
        pencilMarks: _mergeMarks(b, l, r, l.text),
        inkRuns: _mergeSameTextInk(b, l, r),
        passages: _mergePassages(b, l, r, l.text),
        guidedOriginalId: guide,
        referenceOnly: referenceOnly,
        originalCitations: citations,
        originalSlip: slip,
        notebookPhoto: notebookPhoto,
        handwriting: handwriting,
        clearOriginalSlip: slip == null,
        clearGuide: guide == null,
      );
    } else if (b != null && l.text == b.text) {
      pages[l.id] = r.withDetails(
        recordId: movedRecord,
        number: movedNumber,
        writtenOn: b.writtenOn ?? l.writtenOn ?? r.writtenOn,
        pencilMarks: _mergeMarks(b, l, r, r.text),
        inkRuns: r.inkRuns.isNotEmpty || l.inkRuns.isEmpty
            ? r.inkRuns
            : WritingInkRun.afterEdit(
                l.text,
                r.text,
                l.inkRuns,
                remote.inkForRecord(r.recordId),
              ),
        passages: _mergePassages(b, l, r, r.text),
        guidedOriginalId: guide,
        referenceOnly: referenceOnly,
        originalCitations: citations,
        originalSlip: slip,
        notebookPhoto: notebookPhoto,
        handwriting: handwriting,
        clearOriginalSlip: slip == null,
        clearGuide: guide == null,
      );
    } else {
      if (b == null || r.text != b.text) {
        final record = remote.records
            .where((record) => record.id == r.recordId)
            .first;
        keepRemote(record, [r], ' (${r.number}쪽)');
      }
      pages[l.id] = b != null && r.text == b.text
          ? l.withDetails(
              recordId: movedRecord,
              number: movedNumber,
              writtenOn: b.writtenOn ?? l.writtenOn ?? r.writtenOn,
              pencilMarks: _mergeMarks(b, l, r, l.text),
              inkRuns: l.inkRuns.isNotEmpty || r.inkRuns.isEmpty
                  ? l.inkRuns
                  : WritingInkRun.afterEdit(
                      r.text,
                      l.text,
                      r.inkRuns,
                      local.inkForRecord(l.recordId),
                    ),
              passages: _mergePassages(b, l, r, l.text),
              guidedOriginalId: guide,
              referenceOnly: referenceOnly,
              originalCitations: citations,
              originalSlip: slip,
              notebookPhoto: notebookPhoto,
              handwriting: handwriting,
              clearOriginalSlip: slip == null,
              clearGuide: guide == null,
            )
          : l.withDetails(
              recordId: movedRecord,
              number: movedNumber,
              originalCitations: citations,
              originalSlip: slip,
              notebookPhoto: notebookPhoto,
              handwriting: handwriting,
              clearOriginalSlip: slip == null,
            );
    }
  }

  pages.removeWhere((id, _) => purged.contains(id));
  final trash = <String, WritingPage>{};
  for (final id in {...localTrash.keys, ...remoteTrash.keys}) {
    if (purged.contains(id) || pages.containsKey(id)) continue;
    final previous = baseTrash[id],
        here = localTrash[id],
        there = remoteTrash[id];
    final item = sameData(here?.toJson(), previous?.toJson())
        ? there
        : here ?? there;
    if (item != null) trash[id] = item;
  }
  // Resolve competing trash operations without undoing a page moved to a
  // different notebook.
  final survivingRecords = {
    for (final page in pages.values) page.recordId,
    for (final previous in base.pages)
      if (pages[previous.id] case final moved?
          when moved.recordId != previous.recordId)
        previous.recordId,
  };
  for (final previous in [...base.pages, ...trash.values]) {
    if (!purged.contains(previous.id) &&
        survivingRecords.add(previous.recordId)) {
      pages[previous.id] = trash.remove(previous.id) ?? previous;
    }
  }

  // Both devices may independently append "page 2". Keep both IDs and bodies.
  final ordered = [...pages.values, ...trash.values]
    ..sort((a, b) {
      final record = a.recordId.compareTo(b.recordId);
      if (record != 0) {
        return record;
      }
      final number = a.number.compareTo(b.number);
      return number == 0 ? a.id.compareTo(b.id) : number;
    });
  final numbers = <String, int>{};
  final normalized = [
    for (final p in ordered)
      WritingPage(
        id: p.id,
        recordId: p.recordId,
        number: numbers.update(p.recordId, (n) => n + 1, ifAbsent: () => 1),
        text: p.text,
        base: p.base,
        extent: p.extent,
        scroll: p.scroll,
        writtenOn: p.writtenOn,
        pencilMarks: p.pencilMarks,
        inkRuns: p.inkRuns,
        passages: p.passages,
        guidedOriginalId: p.guidedOriginalId,
        referenceOnly: p.referenceOnly,
        originalCitations: p.originalCitations,
        originalSlip: p.originalSlip,
        notebookPhoto: p.notebookPhoto,
        handwriting: p.handwriting,
      ),
  ];
  final allFavorites = {
    ...base.style.favoriteBookIds,
    ...local.style.favoriteBookIds,
    ...remote.style.favoriteBookIds,
  }.toList()..sort();
  // Font selection is one choice. Keep its legacy fallback index and the
  // optional development flag together during simultaneous preference edits.
  final fontStyle =
      local.style.fontIndex != base.style.fontIndex ||
          local.style.useDevelopmentTypeface !=
              base.style.useDevelopmentTypeface
      ? local.style
      : remote.style;
  final style = WritingStyle(
    bookDetails: BookDetailsStyle.fromJson({
      for (final kind in BookDetailKind.values)
        kind.name: _mergeDetailChoice(
          base.style.bookDetails.choice(kind),
          local.style.bookDetails.choice(kind),
          remote.style.bookDetails.choice(kind),
        ).toJson(),
    }),
    paperIndex: _field(
      base.style.paperIndex,
      local.style.paperIndex,
      remote.style.paperIndex,
    ),
    penIndex: _field(
      base.style.penIndex,
      local.style.penIndex,
      remote.style.penIndex,
    ),
    penPreset: local.style.penPreset == base.style.penPreset
        ? remote.style.penPreset
        : local.style.penPreset,
    fontIndex: fontStyle.fontIndex,
    fontSize: _field(
      base.style.fontSize,
      local.style.fontSize,
      remote.style.fontSize,
    ),
    fontSizeExplicit:
        local.style.fontSizeExplicit || remote.style.fontSizeExplicit,
    useDevelopmentTypeface: fontStyle.useDevelopmentTypeface,
    guides: _field(base.style.guides, local.style.guides, remote.style.guides),
    penMotion: _field(
      base.style.penMotion,
      local.style.penMotion,
      remote.style.penMotion,
    ),
    writingSound: _field(
      base.style.writingSound,
      local.style.writingSound,
      remote.style.writingSound,
    ),
    writingSoundVolume: _field(
      base.style.writingSoundVolume,
      local.style.writingSoundVolume,
      remote.style.writingSoundVolume,
    ),
    pageMotion: _field(
      base.style.pageMotion,
      local.style.pageMotion,
      remote.style.pageMotion,
    ),
    pageSound: _field(
      base.style.pageSound,
      local.style.pageSound,
      remote.style.pageSound,
    ),
    favoriteBookIds: allFavorites
        .where(
          (id) => _field(
            base.style.favoriteBookIds.contains(id),
            local.style.favoriteBookIds.contains(id),
            remote.style.favoriteBookIds.contains(id),
          ),
        )
        .toList(),
  );
  var active = _field(
    base.activePageId,
    local.activePageId,
    remote.activePageId,
  );
  if (!normalized.any((p) => p.id == active && !trash.containsKey(p.id))) {
    active = normalized.where((p) => !trash.containsKey(p.id)).firstOrNull?.id;
  }
  final firstTranscriptions = [
    ?local.firstTranscriptionPageId,
    ?remote.firstTranscriptionPageId,
  ]..sort();
  final merged = applyOriginalRemovals(
    Library(
      sourceBooks: local.sourceBooks,
      noteSchedules:
          mergeNoteSchedules(local.noteSchedules, remote.noteSchedules)
              .where(
                (entry) =>
                    normalized.any((page) => page.id == entry.pageId) &&
                    !purged.contains(entry.pageId),
              )
              .toList(),
      worksShelfOrder: local.worksShelfOrder,
      books: books.values.toList()..sort((a, b) => a.id.compareTo(b.id)),
      records: records.values.toList()..sort((a, b) => a.id.compareTo(b.id)),
      pages: normalized.where((p) => !trash.containsKey(p.id)).toList(),
      trashedPages: normalized.where((p) => trash.containsKey(p.id)).toList(),
      purgedPageIds: purgedPageIds,
      activePageId: active,
      firstTranscriptionPageId:
          base.firstTranscriptionPageId ?? firstTranscriptions.firstOrNull,
      writing:
          active != null && _field(base.writing, local.writing, remote.writing),
      style: style,
      sync: local.sync,
      lastBackupAt: local.lastBackupAt,
    ),
    originalRemovals,
  );
  final reconciled = merged.reconcileBookTrash();
  final positions = <String, String>{};
  final localPositions = reconciled.validBookPositions(local.bookPositions);
  final remotePositions = reconciled.validBookPositions(remote.bookPositions);
  for (final book in reconciled.visibleBooks) {
    final previous = base.bookPositions[book.id];
    final here = localPositions[book.id];
    final there = remotePositions[book.id];
    final position = here == null || here == previous ? there ?? here : here;
    if (position != null) positions[book.id] = position;
  }
  final result = reconciled.copy(
    bookPositions: reconciled.validBookPositions(positions),
  );
  result.validate();
  return MergeResult(result, copies);
}
