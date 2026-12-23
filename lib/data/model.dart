import 'dart:convert';
import 'versioned_json.dart';
import 'book_detail_style.dart';
import 'writing_ink.dart';
import 'note_schedule.dart';
export 'note_schedule.dart';
export 'book_detail_style.dart';
export 'writing_ink.dart';

typedef Json = Map<String, dynamic>;

class OriginalReflection {
  const OriginalReflection(this.text, {this.mark});

  final String text;
  final PencilMark? mark;

  Json toJson() => {'text': text, if (mark != null) 'mark': mark!.toJson()};

  factory OriginalReflection.fromJson(Json json) => OriginalReflection(
    json['text'] as String,
    mark: json['mark'] == null
        ? null
        : PencilMark.fromJson(json['mark'] as Json),
  );

  bool isValidFor(String original) {
    final range = mark;
    return text.trim().isNotEmpty &&
        (range == null ||
            (range.start >= 0 &&
                range.end > range.start &&
                range.end <= original.length));
  }
}

class RegisteredOriginal {
  const RegisteredOriginal(
    this.id,
    this.text, {
    this.citation = '',
    this.registeredAt,
    this.reflection,
    this.photoId,
    this.photoRegion,
    this.photoGuide = false,
    this.isFullPage = false,
    this.writingRange,
    this.photoLines = const [],
    this.exerciseParts = const [],
  });

  final String id, text, citation;

  final bool photoGuide;
  bool get usesPhotoGuide =>
      photoId != null && (photoGuide || text.trim().isEmpty);

  bool get canTranscribe => text.trim().isNotEmpty;

  static Uri? webLink(String value) {
    final link = Uri.tryParse(value.trim());
    return link != null &&
            (link.scheme == 'https' || link.scheme == 'http') &&
            link.host.isNotEmpty &&
            !RegExp(r'\s').hasMatch(value.trim())
        ? link
        : null;
  }

  final int? registeredAt;
  final OriginalReflection? reflection;
  final String? photoId;
  final List<double>? photoRegion;
  final bool isFullPage;
  final PencilMark? writingRange;
  final List<OriginalPhotoLine> photoLines;
  final List<OriginalExercisePart> exerciseParts;

  RegisteredOriginal withDetails({
    required OriginalReflection? reflection,
    required PencilMark? writingRange,
    String? photoId,
    bool? photoGuide,
    bool? isFullPage,
    List<double>? photoRegion,
    bool clearPhotoRegion = false,
    List<OriginalPhotoLine>? photoLines,
    List<OriginalExercisePart>? exerciseParts,
    int? registeredAt,
  }) => RegisteredOriginal(
    id,
    text,
    citation: citation,
    registeredAt: registeredAt ?? this.registeredAt,
    reflection: reflection,
    photoId: photoId ?? this.photoId,
    photoRegion: clearPhotoRegion ? null : photoRegion ?? this.photoRegion,
    photoGuide: photoGuide ?? this.photoGuide,
    isFullPage: isFullPage ?? this.isFullPage,
    writingRange: writingRange,
    photoLines: photoLines ?? this.photoLines,
    exerciseParts: exerciseParts ?? this.exerciseParts,
  );

  RegisteredOriginal withReflection(OriginalReflection? value) =>
      withDetails(reflection: value, writingRange: writingRange);

  RegisteredOriginal edited(String text, String citation, {String? newId}) {
    final change = text == this.text
        ? null
        : _TextChange.between(this.text, text);
    final note = reflection;
    final mark = note?.mark;
    final previousRange = writingRange;
    final range = previousRange == null
        ? null
        : change?.updatedRange(previousRange) ?? previousRange;
    return RegisteredOriginal(
      newId ?? id,
      text,
      citation: citation,
      registeredAt: registeredAt,
      reflection: note == null || mark == null || change == null
          ? note
          : OriginalReflection(note.text, mark: change.unchangedRange(mark)),
      photoId: photoId,
      photoRegion: photoRegion,
      photoGuide: photoGuide,
      isFullPage: isFullPage,
      writingRange: range != null && validOriginalRange(text, range)
          ? range
          : null,
      exerciseParts: change == null
          ? exerciseParts
          : [
              for (final part in exerciseParts)
                if (change.partRange(part.range) case final range?
                    when validOriginalRange(text, range))
                  part.withRange(range),
            ],
      photoLines: change == null
          ? photoLines
          : [
              for (final line in photoLines)
                if (change.unchangedRange(line.range) case final range?
                    when validOriginalRange(text, range))
                  OriginalPhotoLine(
                    range,
                    line.left,
                    line.top,
                    line.right,
                    line.bottom,
                  ),
            ],
    );
  }

  Json toJson() => {
    'id': id,
    'text': text,
    'citation': citation,
    if (registeredAt != null) 'registeredAt': registeredAt,
    if (reflection != null) 'reflection': reflection!.toJson(),
    if (photoId != null) 'photoId': photoId,
    if (photoRegion != null) 'photoRegion': photoRegion,
    if (photoGuide) 'photoGuide': true,
    if (isFullPage) 'isFullPage': true,
    if (writingRange != null) 'writingRange': writingRange!.toJson(),
    if (photoLines.isNotEmpty)
      'photoLines': photoLines.map((line) => line.toJson()).toList(),
    if (exerciseParts.isNotEmpty)
      'exerciseParts': exerciseParts.map((part) => part.toJson()).toList(),
  };

  factory RegisteredOriginal.fromJson(Json j) => RegisteredOriginal(
    j['id'] as String,
    j['text'] as String,
    citation: j['citation'] as String,
    registeredAt: j['registeredAt'] as int?,
    reflection: j['reflection'] == null
        ? null
        : OriginalReflection.fromJson(j['reflection'] as Json),
    photoId: j['photoId'] as String?,
    photoRegion: (j['photoRegion'] as List?)
        ?.map((value) => (value as num).toDouble())
        .toList(),
    photoGuide: j['photoGuide'] as bool? ?? false,
    isFullPage: j['isFullPage'] as bool? ?? false,
    writingRange: j['writingRange'] == null
        ? null
        : PencilMark.fromJson(j['writingRange'] as Json),
    photoLines: [
      for (final line in (j['photoLines'] as List?) ?? const [])
        OriginalPhotoLine.fromJson(line as List),
    ],
    exerciseParts: [
      for (final part in (j['exerciseParts'] as List?) ?? const [])
        OriginalExercisePart.fromJson(part as Json),
    ],
  );

  static List<RegisteredOriginal> read(Object? value) => [
    for (final item in (value as List?) ?? const [])
      RegisteredOriginal.fromJson(item as Json),
  ];

  static bool validList(List<RegisteredOriginal> values) =>
      values.map((value) => value.id).toSet().length == values.length &&
      values.every(
        (value) =>
            value.id.isNotEmpty &&
            value.id.length <= 250 &&
            (value.canTranscribe ||
                value.photoId != null ||
                webLink(value.citation) != null) &&
            value.text.length <= 50000 &&
            value.citation.length <= 500 &&
            (value.registeredAt == null || value.registeredAt! > 0) &&
            (!value.photoGuide || value.photoId != null) &&
            (value.photoId == null || _photoId.hasMatch(value.photoId!)) &&
            (value.photoRegion == null ||
                (value.photoId != null &&
                    validPhotoRegion(value.photoRegion!))) &&
            (value.writingRange == null ||
                (value.isFullPage &&
                    validOriginalRange(value.text, value.writingRange!))) &&
            (value.photoLines.isEmpty ||
                (value.isFullPage &&
                    value.photoId != null &&
                    OriginalPhotoLine.validList(
                      value.text,
                      value.photoLines,
                    ))) &&
            (value.exerciseParts.isEmpty ||
                (value.isFullPage &&
                    value.photoId != null &&
                    OriginalExercisePart.validList(
                      value.text,
                      value.exerciseParts,
                    ))) &&
            (value.reflection?.isValidFor(value.text) ?? true),
      );
}

bool validPhotoRegion(List<double> values) =>
    values.length == 4 &&
    values.every((value) => value >= 0 && value <= 1) &&
    values[0] < values[2] &&
    values[1] < values[3];

final _photoId = RegExp(r'^[a-f0-9]{64}$');

bool validOriginalPhotoId(String id) => _photoId.hasMatch(id);

bool validOriginalRange(String text, PencilMark range) {
  bool atCharacterBoundary(int index) =>
      index == text.length || (text.codeUnitAt(index) & 0xfc00) != 0xdc00;
  return range.start >= 0 &&
      range.end > range.start &&
      range.end <= text.length &&
      atCharacterBoundary(range.start) &&
      atCharacterBoundary(range.end) &&
      text.substring(range.start, range.end).trim().isNotEmpty;
}

enum ExercisePartKind { problem, explanation, personalSolution }

/// A classified passage on a photographed page. A question may have any
/// combination of these parts. The range uses the saved original's text.
class OriginalExercisePart {
  const OriginalExercisePart(this.question, this.label, this.kind, this.range);

  final int question;
  final String label;
  final ExercisePartKind kind;
  final PencilMark range;

  OriginalExercisePart withRange(PencilMark value) =>
      OriginalExercisePart(question, label, kind, value);

  Json toJson() => {
    'question': question,
    'label': label,
    'kind': kind.name,
    'range': range.toJson(),
  };

  factory OriginalExercisePart.fromJson(Json json) => OriginalExercisePart(
    json['question'] as int,
    json['label'] as String,
    ExercisePartKind.values.byName(json['kind'] as String),
    PencilMark.fromJson(json['range'] as Json),
  );

  static bool validList(String text, List<OriginalExercisePart> parts) {
    if (parts.length > OriginalPhotoLine.limit) return false;
    var end = 0;
    final labels = <int, String>{};
    for (final part in parts) {
      if (part.question < 1 ||
          part.question > 100000 ||
          part.label.trim().isEmpty ||
          part.label.length > 40 ||
          (labels[part.question] != null &&
              labels[part.question] != part.label) ||
          part.range.start < end ||
          !validOriginalRange(text, part.range)) {
        return false;
      }
      labels[part.question] = part.label;
      end = part.range.end;
    }
    return true;
  }
}

/// Text offsets and the rectangle of a line in the oriented original photo.
class OriginalPhotoLine {
  const OriginalPhotoLine(
    this.range,
    this.left,
    this.top,
    this.right,
    this.bottom,
  );

  static const coordinateScale = 10000;
  static const limit = 500;
  final PencilMark range;
  final int left, top, right, bottom;

  List<int> toJson() => [range.start, range.end, left, top, right, bottom];

  factory OriginalPhotoLine.fromJson(List<dynamic> value) {
    if (value.length != 6) throw const FormatException('Invalid photo line');
    return OriginalPhotoLine(
      PencilMark(value[0] as int, value[1] as int),
      value[2] as int,
      value[3] as int,
      value[4] as int,
      value[5] as int,
    );
  }

  static bool validList(String text, List<OriginalPhotoLine> lines) {
    if (lines.length > limit) return false;
    var end = 0;
    for (final line in lines) {
      if (line.range.start < end ||
          !validOriginalRange(text, line.range) ||
          line.left < 0 ||
          line.top < 0 ||
          line.right > coordinateScale ||
          line.bottom > coordinateScale ||
          line.left >= line.right ||
          line.top >= line.bottom) {
        return false;
      }
      end = line.range.end;
    }
    return true;
  }
}

enum ShelfDisplay { cover, spine, stack }

typedef ShelfPlacement = ({int row, int order, ShelfDisplay display});

ShelfPlacement? readShelfPlacement(Object? value) {
  if (value == null) return null;
  if (value case {
    'row': final int row,
    'order': final int order,
    'display': final String name,
  } when row >= 0 && order >= 0) {
    final display = ShelfDisplay.values
        .where((item) => item.name == name)
        .firstOrNull;
    if (display != null) return (row: row, order: order, display: display);
  }
  throw const FormatException('책장 배치를 읽을 수 없습니다.');
}

Json shelfPlacementJson(ShelfPlacement placement) => {
  'row': placement.row,
  'order': placement.order,
  'display': placement.display.name,
};

/// A catalog work placed beside notebooks, without creating a writing book.
class ShelfSourceBook {
  const ShelfSourceBook({
    required this.key,
    required this.title,
    required this.author,
    this.edition,
    this.placement,
    this.usesLegacyShelfOrder = false,
  });

  final String key, title, author;
  final String? edition;
  final ShelfPlacement? placement;
  final bool usesLegacyShelfOrder;

  String get id => 'catalog:$key';

  ShelfSourceBook copy({
    String? edition,
    ShelfPlacement? placement,
    bool? usesLegacyShelfOrder,
  }) => ShelfSourceBook(
    key: key,
    title: title,
    author: author,
    edition: edition ?? this.edition,
    placement: placement ?? this.placement,
    usesLegacyShelfOrder: usesLegacyShelfOrder ?? this.usesLegacyShelfOrder,
  );

  Json toJson() => {
    'key': key,
    'title': title,
    'author': author,
    if (edition != null) 'edition': edition,
    if (!usesLegacyShelfOrder) 'shelfOrderVersion': 2,
    if (placement != null) 'placement': shelfPlacementJson(placement!),
  };

  static List<ShelfSourceBook> read(Object? value) => [
    for (final entry in value as List? ?? const [])
      ShelfSourceBook(
        key: entry['key'] as String,
        title: entry['title'] as String,
        author: entry['author'] as String,
        edition: entry['edition'] as String?,
        placement: readShelfPlacement(entry['placement']),
        usesLegacyShelfOrder: entry['shelfOrderVersion'] != 2,
      ),
  ];

  bool get isValid =>
      RegExp(r'^[a-z0-9-]{1,120}$').hasMatch(key) &&
      title.trim().isNotEmpty &&
      title.length <= 250 &&
      author.length <= 250 &&
      (edition?.length ?? 0) <= 1000;
}

class Book {
  const Book({
    required this.id,
    required this.title,
    this.author = '',
    this.owner = '',
    this.coverIndex,
    this.paperIndex,
    this.shelfPlacement,
    this.detailOverrides = const {},
    this.writingTools = const BookWritingTools(),
    this.originals = const [],
    this.trashedPageIds,
    this.modifiedAt = 0,
  });
  final String id, title, author, owner;
  final int? coverIndex, paperIndex;
  final ShelfPlacement? shelfPlacement;
  final Map<BookDetailKind, BookDetailChoice> detailOverrides;
  final BookWritingTools writingTools;
  final List<RegisteredOriginal> originals;

  /// Null for a book on the shelf; otherwise the pages moved with the book.
  final List<String>? trashedPageIds;
  bool get isTrashed => trashedPageIds != null;
  final int modifiedAt;
  Book copy({
    String? title,
    String? owner,
    int? coverIndex,
    int? paperIndex,
    bool useDefaultPaper = false,
    ShelfPlacement? shelfPlacement,
    Map<BookDetailKind, BookDetailChoice>? detailOverrides,
    BookWritingTools? writingTools,
    List<RegisteredOriginal>? originals,
    List<String>? trashedPageIds,
    bool restoreFromTrash = false,
    int? modifiedAt,
  }) => Book(
    id: id,
    title: title ?? this.title,
    author: author,
    owner: owner ?? this.owner,
    coverIndex: coverIndex ?? this.coverIndex,
    paperIndex: useDefaultPaper ? null : paperIndex ?? this.paperIndex,
    shelfPlacement: shelfPlacement ?? this.shelfPlacement,
    detailOverrides: detailOverrides ?? this.detailOverrides,
    writingTools: writingTools ?? this.writingTools,
    originals: originals ?? this.originals,
    trashedPageIds: restoreFromTrash
        ? null
        : trashedPageIds ?? this.trashedPageIds,
    modifiedAt: modifiedAt ?? this.modifiedAt,
  );
  Json toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'owner': owner,
    if (coverIndex != null) 'coverIndex': coverIndex,
    if (paperIndex != null) 'paperIndex': paperIndex,
    if (shelfPlacement != null)
      'shelfPlacement': shelfPlacementJson(shelfPlacement!),
    if (detailOverrides.isNotEmpty)
      'detailOverrides': {
        for (final kind in BookDetailKind.values)
          if (detailOverrides.containsKey(kind))
            kind.name: detailOverrides[kind]!.toJson(),
      },
    if (!writingTools.isEmpty) 'writingTools': writingTools.toJson(),
    if (originals.isNotEmpty)
      'originals': originals.map((o) => o.toJson()).toList(),
    if (trashedPageIds != null) 'trashedPageIds': trashedPageIds,
    if (modifiedAt != 0) 'modifiedAt': modifiedAt,
  };
  factory Book.fromJson(Json j) {
    final cover = j['coverIndex'] as int?;
    final paper = j['paperIndex'] as int?;
    if ((cover != null && (cover < 0 || cover > 2)) ||
        (paper != null && (paper < 0 || paper > 3))) {
      throw const FormatException('알 수 없는 책 재질 설정입니다.');
    }
    return Book(
      id: j['id'] as String,
      title: j['title'] as String,
      author: j['author'] as String,
      owner: j['owner'] as String? ?? '',
      coverIndex: cover,
      paperIndex: paper,
      shelfPlacement: readShelfPlacement(j['shelfPlacement']),
      detailOverrides: j.containsKey('detailOverrides')
          ? readDetailOverrides(j['detailOverrides'])
          : const {},
      writingTools: j.containsKey('writingTools')
          ? BookWritingTools.fromJson(j['writingTools'] as Json)
          : const BookWritingTools(),
      originals: RegisteredOriginal.read(j['originals']),
      trashedPageIds: j.containsKey('trashedPageIds')
          ? List<String>.from(j['trashedPageIds'] as List)
          : null,
      modifiedAt: j['modifiedAt'] as int? ?? 0,
    );
  }

  static Map<BookDetailKind, BookDetailChoice> readDetailOverrides(
    Object? value,
  ) {
    if (value is! Json) {
      throw const FormatException('책 꾸밈 설정을 확인할 수 없습니다.');
    }
    final details = BookDetailsStyle.fromJson(value);
    return Map.unmodifiable({
      for (final kind in BookDetailKind.values)
        if (value.containsKey(kind.name)) kind: details.choice(kind),
    });
  }
}

/// UTF-16 offsets, matching Flutter's selection. These never alter input values.
class PencilMark {
  const PencilMark(this.start, this.end);
  final int start, end;
  Json toJson() => {'start': start, 'end': end};
  factory PencilMark.fromJson(Json j) =>
      PencilMark(j['start'] as int, j['end'] as int);

  static List<PencilMark> normalize(Iterable<PencilMark> values) {
    final sorted = values.toList()..sort((a, b) => a.start.compareTo(b.start));
    final result = <PencilMark>[];
    for (final mark in sorted) {
      if (mark.end <= mark.start) continue;
      if (result.isNotEmpty && mark.start <= result.last.end) {
        final previous = result.removeLast();
        result.add(
          PencilMark(
            previous.start,
            mark.end > previous.end ? mark.end : previous.end,
          ),
        );
      } else {
        result.add(mark);
      }
    }
    return result;
  }

  /// Retains the passage when corrections replace characters within it.
  PencilMark afterCorrection(String before, String after) {
    if (before == after) return this;
    if (start == 0 && end == before.length) return PencilMark(0, after.length);
    return _TextChange.between(before, after).updatedRange(this);
  }

  /// Retain an exercise section only when a correction is unambiguous.
  PencilMark? afterSectionCorrection(String before, String after) =>
      before == after
      ? this
      : _TextChange.between(before, after).partRange(this);

  /// Preserve unaffected characters; freshly replaced text is left unmarked.
  static List<PencilMark> afterEdit(
    String before,
    String after,
    List<PencilMark> marks,
  ) {
    if (before == after || marks.isEmpty) return marks;
    final change = _TextChange.between(before, after);
    final prefix = change.start, oldEnd = change.oldEnd, delta = change.delta;
    return normalize([
      for (final mark in marks) ...[
        if (mark.start < prefix)
          PencilMark(mark.start, mark.end < prefix ? mark.end : prefix),
        if (mark.end > oldEnd)
          PencilMark(
            (mark.start > oldEnd ? mark.start : oldEnd) + delta,
            mark.end + delta,
          ),
      ],
    ]);
  }
}

class _TextChange {
  const _TextChange(this.start, this.oldEnd, this.newEnd);

  final int start, oldEnd, newEnd;
  int get delta => newEnd - oldEnd;

  factory _TextChange.between(String before, String after) {
    var prefix = 0;
    while (prefix < before.length &&
        prefix < after.length &&
        before.codeUnitAt(prefix) == after.codeUnitAt(prefix)) {
      prefix++;
    }
    var oldEnd = before.length, newEnd = after.length;
    while (oldEnd > prefix &&
        newEnd > prefix &&
        before.codeUnitAt(oldEnd - 1) == after.codeUnitAt(newEnd - 1)) {
      oldEnd--;
      newEnd--;
    }
    // Keep emoji surrogate pairs together even when two emoji share a prefix.
    bool splitsPair(String value, int offset) =>
        offset > 0 &&
        offset < value.length &&
        value.codeUnitAt(offset - 1) >= 0xd800 &&
        value.codeUnitAt(offset - 1) <= 0xdbff &&
        value.codeUnitAt(offset) >= 0xdc00 &&
        value.codeUnitAt(offset) <= 0xdfff;
    if (splitsPair(before, prefix) || splitsPair(after, prefix)) prefix--;
    if (splitsPair(before, oldEnd) || splitsPair(after, newEnd)) {
      oldEnd++;
      newEnd++;
    }
    return _TextChange(prefix, oldEnd, newEnd);
  }

  PencilMark? unchangedRange(PencilMark range) {
    if (range.end <= start) return range;
    if (range.start >= oldEnd) {
      return PencilMark(range.start + delta, range.end + delta);
    }
    return null;
  }

  // Preserve a category when the correction is contained in that part. A
  // replacement crossing categories cannot reliably inherit either label.
  PencilMark? partRange(PencilMark range) {
    if ((start < oldEnd && range.start <= start && oldEnd <= range.end) ||
        (range.start < start && oldEnd < range.end)) {
      return updatedRange(range);
    }
    return unchangedRange(range);
  }

  PencilMark updatedRange(PencilMark range) {
    final unchanged = unchangedRange(range);
    if (unchanged != null) return unchanged;
    return PencilMark(
      range.start <= start ? range.start : start,
      range.end >= oldEnd ? range.end + delta : newEnd,
    );
  }
}

class WritingRecord {
  const WritingRecord({
    required this.id,
    this.bookId,
    required this.title,
    this.source = '',
    this.titleIsManual = false,
    this.sourceParagraph = 0,
    this.originals = const [],
    this.thought = '',
    this.keepWithoutBook = false,
  });
  final String id, title, source, thought;
  final String? bookId;
  final int sourceParagraph;
  final bool titleIsManual;
  final bool keepWithoutBook;
  final List<RegisteredOriginal> originals;

  WritingRecord copy({
    String? bookId,
    String? title,
    bool? titleIsManual,
    String? source,
    int? sourceParagraph,
    List<RegisteredOriginal>? originals,
    String? thought,
    bool? keepWithoutBook,
  }) => WritingRecord(
    id: id,
    bookId: bookId ?? this.bookId,
    title: title ?? this.title,
    titleIsManual: titleIsManual ?? this.titleIsManual,
    source: source ?? this.source,
    sourceParagraph: sourceParagraph ?? this.sourceParagraph,
    originals: originals ?? this.originals,
    thought: thought ?? this.thought,
    keepWithoutBook: keepWithoutBook ?? this.keepWithoutBook,
  );
  Json toJson() => {
    'id': id,
    'bookId': bookId,
    'title': title,
    if (titleIsManual) 'titleIsManual': true,
    'source': source,
    if (sourceParagraph != 0) 'sourceParagraph': sourceParagraph,
    if (thought.isNotEmpty) 'thought': thought,
    if (keepWithoutBook) 'keepWithoutBook': true,
    if (originals.isNotEmpty)
      'originals': originals.map((o) => o.toJson()).toList(),
  };
  factory WritingRecord.fromJson(Json j) => WritingRecord(
    id: j['id'] as String,
    bookId: j['bookId'] as String?,
    title: j['title'] as String,
    titleIsManual: j['titleIsManual'] as bool? ?? false,
    source: j['source'] as String? ?? '',
    sourceParagraph: j['sourceParagraph'] as int? ?? 0,
    originals: RegisteredOriginal.read(j['originals']),
    thought: j['thought'] as String? ?? '',
    keepWithoutBook: j['keepWithoutBook'] == true,
  );
}

/// A transcription that starts at a UTF-16 offset on the physical page.
class PagePassage {
  const PagePassage({
    required this.id,
    required this.start,
    this.source = '',
    this.citation = '',
    this.paragraph = 0,
    this.sourceOffset = 0,
    this.continued = false,
    this.attached = false,
    this.original,
    this.referenceOnly = false,
    this.following = false,
    this.resume,
  });

  final String id, source, citation;
  final int start, paragraph, sourceOffset;
  final bool continued, attached, referenceOnly, following;
  final RegisteredOriginal? original;
  final ({int writing, int source})? resume;

  ({int writing, int source}) comparisonStartAt(int caret) {
    final point = resume;
    return point != null && caret >= point.writing
        ? point
        : (writing: start, source: sourceOffset);
  }

  PagePassage copy({
    int? start,
    String? source,
    String? citation,
    int? paragraph,
    int? sourceOffset,
    bool? continued,
    bool? attached,
    RegisteredOriginal? original,
    bool? referenceOnly,
    bool? following,
    ({int writing, int source})? resume,
    bool clearOriginal = false,
  }) => PagePassage(
    id: id,
    start: start ?? this.start,
    source: source ?? this.source,
    citation: citation ?? this.citation,
    paragraph: paragraph ?? this.paragraph,
    sourceOffset: sourceOffset ?? this.sourceOffset,
    continued: continued ?? this.continued,
    attached: attached ?? this.attached,
    original: clearOriginal ? null : original ?? this.original,
    referenceOnly: referenceOnly ?? this.referenceOnly,
    following: following ?? this.following,
    resume: resume ?? this.resume,
  );

  Json toJson() => {
    'id': id,
    'start': start,
    'source': source,
    'citation': citation,
    'paragraph': paragraph,
    'sourceOffset': sourceOffset,
    if (continued) 'continued': true,
    if (attached) 'attached': true,
    if (original != null) 'original': original!.toJson(),
    if (referenceOnly) 'referenceOnly': true,
    if (following) 'following': true,
    if (resume case final point?)
      'resume': {'writing': point.writing, 'source': point.source},
  };

  factory PagePassage.fromJson(Json j) => PagePassage(
    id: j['id'] as String,
    start: j['start'] as int,
    source: j['source'] as String,
    citation: j['citation'] as String,
    paragraph: j['paragraph'] as int,
    sourceOffset: j['sourceOffset'] as int,
    continued: j['continued'] as bool? ?? false,
    attached: j['attached'] as bool? ?? (j['id'] as String).startsWith('link-'),
    original: j['original'] == null
        ? null
        : RegisteredOriginal.fromJson(j['original'] as Json),
    referenceOnly: j['referenceOnly'] as bool? ?? false,
    following: j['following'] as bool? ?? false,
    resume: switch (j['resume']) {
      null => null,
      {'writing': final int writing, 'source': final int source} => (
        writing: writing,
        source: source,
      ),
      _ => throw const FormatException('필사 위치를 확인할 수 없습니다.'),
    },
  );

  static List<PagePassage> afterEdit(
    String before,
    String after,
    List<PagePassage> passages, {
    int? insertionEnd,
  }) {
    if (passages.isEmpty || before == after) return passages;
    var prefix = 0;
    while (prefix < before.length &&
        prefix < after.length &&
        before.codeUnitAt(prefix) == after.codeUnitAt(prefix)) {
      prefix++;
    }
    // A repeated character (often a newline) can make the common prefix
    // extend past the place where the user actually inserted text.
    if (insertionEnd != null && after.length > before.length) {
      final start = insertionEnd - (after.length - before.length);
      if (start >= 0 &&
          start < prefix &&
          after.startsWith(before.substring(start), insertionEnd)) {
        prefix = start;
      }
    }
    var oldEnd = before.length;
    var newEnd = after.length;
    while (oldEnd > prefix &&
        newEnd > prefix &&
        before.codeUnitAt(oldEnd - 1) == after.codeUnitAt(newEnd - 1)) {
      oldEnd--;
      newEnd--;
    }
    int shift(int offset, {bool following = false}) {
      if (offset == prefix && oldEnd == prefix && following) return newEnd;
      if (offset <= prefix) return offset;
      return offset < oldEnd ? prefix : offset + newEnd - oldEnd;
    }

    return [
      for (final entry in passages)
        entry.copy(
          start: shift(entry.start, following: entry.following),
          resume: switch (entry.resume) {
            final point? => (
              writing: shift(
                point.writing,
                following: entry.following && point.writing == entry.start,
              ),
              source: point.source,
            ),
            null => null,
          },
        ),
    ];
  }
}

/// A photographed page from the writer's notebook. Crops reference the same
/// original bytes; an empty crop list displays the whole photograph.
class NotebookPhoto {
  const NotebookPhoto(this.photoId, {this.clips = const []});
  static const clipLimit = 64;
  final String photoId;
  final List<List<double>> clips;
  bool get isValid =>
      validOriginalPhotoId(photoId) &&
      clips.length <= clipLimit &&
      clips.every(validPhotoRegion);
  List<List<double>?> get displayRegions => clips.isEmpty ? [null] : clips;
  Json toJson() => {'photoId': photoId, if (clips.isNotEmpty) 'clips': clips};
  factory NotebookPhoto.fromJson(Json json) => NotebookPhoto(
    json['photoId'] as String,
    clips: (json['clips'] as List? ?? [])
        .map(
          (region) => (region as List)
              .map((number) => (number as num).toDouble())
              .toList(),
        )
        .toList(),
  );
}

/// A preserved pen input and the text accepted by the writer at that time.
/// The manuscript remains editable independently of this original.
class HandwritingSample {
  const HandwritingSample({
    required this.id,
    required this.text,
    required this.strokes,
    required this.color,
  });

  static const width = 680.0;
  static const height = 240.0;
  final String id, text;
  final int color;
  final List<List<HandwritingPoint>> strokes;

  bool get isValid =>
      id.isNotEmpty &&
      id.length <= 250 &&
      text.isNotEmpty &&
      text.length <= 50000 &&
      color >= 0 &&
      color <= 2 &&
      strokes.isNotEmpty &&
      strokes.every(
        (stroke) => stroke.isNotEmpty && stroke.every((point) => point.isValid),
      );

  Json toJson() => {
    'id': id,
    'text': text,
    'color': color,
    'strokes': strokes
        .map((stroke) => stroke.map((point) => point.toJson()).toList())
        .toList(),
  };

  factory HandwritingSample.fromJson(Json json) => HandwritingSample(
    id: json['id'] as String,
    text: json['text'] as String,
    color: json['color'] as int,
    strokes: (json['strokes'] as List)
        .map(
          (stroke) => (stroke as List)
              .map((point) => HandwritingPoint.fromJson(point as List))
              .toList(),
        )
        .toList(),
  );
}

class HandwritingPoint {
  const HandwritingPoint(this.x, this.y, this.time);
  final double x, y;
  final int time;

  bool get isValid =>
      x.isFinite &&
      y.isFinite &&
      x >= 0 &&
      x <= HandwritingSample.width &&
      y >= 0 &&
      y <= HandwritingSample.height &&
      time >= 0;

  List<num> toJson() => [x, y, time];
  factory HandwritingPoint.fromJson(List point) => HandwritingPoint(
    (point[0] as num).toDouble(),
    (point[1] as num).toDouble(),
    point[2] as int,
  );
}

class WritingPage {
  const WritingPage({
    required this.id,
    required this.recordId,
    required this.number,
    this.text = '',
    this.base = 0,
    this.extent = 0,
    this.scroll = 0,
    this.writtenOn,
    this.pencilMarks = const [],
    this.inkRuns = const [],
    this.passages = const [],
    this.guidedOriginalId,
    this.referenceOnly = false,
    this.originalCitations = const [],
    this.originalSlip,
    this.notebookPhoto,
    this.handwriting = const [],
  });
  final String id, recordId, text;
  final int number, base, extent;
  final double scroll;
  final String? writtenOn;
  final List<PencilMark> pencilMarks;
  final List<WritingInkRun> inkRuns;
  final List<PagePassage> passages;
  final String? guidedOriginalId;
  final bool referenceOnly;
  final List<String> originalCitations;
  final RegisteredOriginal? originalSlip;
  final NotebookPhoto? notebookPhoto;
  final List<HandwritingSample> handwriting;
  bool get hasContent =>
      text.trim().isNotEmpty || notebookPhoto != null || handwriting.isNotEmpty;

  WritingPage rememberOriginalCitation(String citation) =>
      citation.trim().isEmpty || originalCitations.contains(citation)
      ? this
      : withDetails(originalCitations: [...originalCitations, citation]);

  PagePassage? passageAt(int offset) {
    PagePassage? active;
    for (final entry in passages) {
      if (entry.start <= offset &&
          (active == null || entry.start >= active.start)) {
        active = entry;
      }
    }
    return active;
  }

  WritingPage withDetails({
    String? recordId,
    int? number,
    String? writtenOn,
    List<PencilMark>? pencilMarks,
    List<WritingInkRun>? inkRuns,
    List<PagePassage>? passages,
    String? guidedOriginalId,
    bool clearGuide = false,
    bool? referenceOnly,
    List<String>? originalCitations,
    RegisteredOriginal? originalSlip,
    bool clearOriginalSlip = false,
    NotebookPhoto? notebookPhoto,
    List<HandwritingSample>? handwriting,
  }) => WritingPage(
    id: id,
    recordId: recordId ?? this.recordId,
    number: number ?? this.number,
    text: text,
    base: base,
    extent: extent,
    scroll: scroll,
    writtenOn: writtenOn ?? this.writtenOn,
    pencilMarks: pencilMarks ?? this.pencilMarks,
    inkRuns: inkRuns ?? this.inkRuns,
    passages: passages ?? this.passages,
    guidedOriginalId: clearGuide
        ? null
        : guidedOriginalId ?? this.guidedOriginalId,
    referenceOnly: !clearGuide && (referenceOnly ?? this.referenceOnly),
    originalCitations: originalCitations ?? this.originalCitations,
    originalSlip: clearOriginalSlip ? null : originalSlip ?? this.originalSlip,
    notebookPhoto: notebookPhoto ?? this.notebookPhoto,
    handwriting: handwriting ?? this.handwriting,
  );
  WritingPage rememberInk(WritingInk ink) => text.isEmpty || inkRuns.isNotEmpty
      ? this
      : withDetails(inkRuns: [WritingInkRun(0, text.length, ink)]);

  WritingPage edited({
    required String text,
    required int base,
    required int extent,
    required double scroll,
    WritingInk? ink,
  }) => WritingPage(
    id: id,
    recordId: recordId,
    number: number,
    text: text,
    base: base,
    extent: extent,
    scroll: scroll,
    writtenOn: writtenOn,
    pencilMarks: PencilMark.afterEdit(this.text, text, pencilMarks),
    inkRuns: ink == null && inkRuns.isEmpty
        ? inkRuns
        : WritingInkRun.afterEdit(
            this.text,
            text,
            ink == null ? inkRuns : rememberInk(ink).inkRuns,
            ink ?? inkRuns.last.ink,
            previousStart: base >= 0 && this.base >= 0 && this.extent >= 0
                ? (this.base < this.extent ? this.base : this.extent)
                : null,
            previousEnd: this.base < this.extent ? this.extent : this.base,
            caret: base == extent ? extent : null,
          ),
    passages: PagePassage.afterEdit(
      this.text,
      text,
      passages,
      insertionEnd: base == extent ? extent : null,
    ),
    guidedOriginalId: guidedOriginalId,
    referenceOnly: referenceOnly,
    originalCitations: originalCitations,
    originalSlip: originalSlip,
    notebookPhoto: notebookPhoto,
    handwriting: handwriting,
  );
  Json toJson() => {
    'id': id,
    'recordId': recordId,
    'number': number,
    'text': text,
    'base': base,
    'extent': extent,
    'scroll': scroll,
    if (writtenOn != null) 'writtenOn': writtenOn,
    'pencilMarks': pencilMarks.map((m) => m.toJson()).toList(),
    if (inkRuns.isNotEmpty)
      'inkRuns': inkRuns.map((run) => run.toJson()).toList(),
    if (guidedOriginalId != null) 'guidedOriginalId': guidedOriginalId,
    if (referenceOnly) 'referenceOnly': true,
    if (originalCitations.isNotEmpty) 'originalCitations': originalCitations,
    if (originalSlip != null) 'originalSlip': originalSlip!.toJson(),
    if (notebookPhoto != null) 'notebookPhoto': notebookPhoto!.toJson(),
    if (handwriting.isNotEmpty)
      'handwriting': handwriting.map((sample) => sample.toJson()).toList(),
    if (passages.isNotEmpty)
      'passages': passages.map((entry) => entry.toJson()).toList(),
  };
  factory WritingPage.fromJson(Json j) => WritingPage(
    id: j['id'] as String,
    recordId: j['recordId'] as String,
    number: j['number'] as int,
    text: j['text'] as String,
    base: j['base'] as int,
    extent: j['extent'] as int,
    scroll: (j['scroll'] as num).toDouble(),
    writtenOn: j['writtenOn'] as String?,
    guidedOriginalId: j['guidedOriginalId'] as String?,
    referenceOnly: j['referenceOnly'] as bool? ?? false,
    originalCitations: List<String>.from(j['originalCitations'] as List? ?? []),
    handwriting: (j['handwriting'] as List? ?? [])
        .map((sample) => HandwritingSample.fromJson(sample as Json))
        .toList(),
    notebookPhoto: j['notebookPhoto'] == null
        ? null
        : NotebookPhoto.fromJson(j['notebookPhoto'] as Json),
    originalSlip: j['originalSlip'] == null
        ? null
        : RegisteredOriginal.fromJson(j['originalSlip'] as Json),
    passages: (j['passages'] as List? ?? [])
        .map((entry) => PagePassage.fromJson(entry as Json))
        .toList(),
    inkRuns: (j['inkRuns'] as List? ?? [])
        .map((run) => WritingInkRun.fromJson(run as Json))
        .toList(),
    pencilMarks: (j['pencilMarks'] as List? ?? [])
        .map((m) => PencilMark.fromJson(m as Json))
        .toList(),
  );
}

/// Only settings explicitly chosen for this book. Missing values inherit
/// the corresponding library default.
class BookWritingTools {
  const BookWritingTools({
    this.pen,
    this.color,
    this.typeface,
    this.fontSize,
    this.guides,
  });

  final WritingPenPreset? pen;
  // Typeface 0 is 쓰는 인간체. Values 1–3 map to the bundled font choices.
  final int? color, typeface;
  final double? fontSize;
  final bool? guides;

  bool get isEmpty =>
      pen == null &&
      color == null &&
      typeface == null &&
      fontSize == null &&
      guides == null;

  bool get isValid =>
      (color == null || color! >= 0 && color! <= 2) &&
      (typeface == null || typeface! >= 0 && typeface! <= 3) &&
      (fontSize == null ||
          fontSize!.isFinite &&
              fontSize! >= WritingStyle.minFontSize &&
              fontSize! <= WritingStyle.maxFontSize);

  WritingStyle applyTo(WritingStyle defaults) => defaults.copy(
    penPreset: pen,
    penIndex: color,
    useDevelopmentTypeface: typeface == null ? null : typeface == 0,
    fontIndex: typeface != null && typeface! > 0 ? typeface! - 1 : null,
    fontSize: fontSize,
    guides: guides,
  );

  BookWritingTools withChanges(BookWritingTools changes) => BookWritingTools(
    pen: changes.pen ?? pen,
    color: changes.color ?? color,
    typeface: changes.typeface ?? typeface,
    fontSize: changes.fontSize ?? fontSize,
    guides: changes.guides ?? guides,
  );

  Json toJson() => {
    if (pen != null) 'pen': pen!.name,
    if (color != null) 'color': color,
    if (typeface != null) 'typeface': typeface,
    if (fontSize != null) 'fontSize': fontSize,
    if (guides != null) 'guides': guides,
  };

  factory BookWritingTools.fromJson(Json json) {
    final pen = WritingPenPreset.values
        .where((value) => value.name == json['pen'])
        .firstOrNull;
    final tools = BookWritingTools(
      pen: pen,
      color: json['color'] as int?,
      typeface: json['typeface'] as int?,
      fontSize: (json['fontSize'] as num?)?.toDouble(),
      guides: json['guides'] as bool?,
    );
    if ((json.containsKey('pen') && pen == null) || !tools.isValid) {
      throw const FormatException('책의 쓰기 도구 설정을 확인할 수 없습니다.');
    }
    return tools;
  }
}

class WritingStyle {
  const WritingStyle({
    this.paperIndex = 0,
    this.penIndex = 1,
    this.penPreset = WritingPenPreset.hexagonal,
    this.fontIndex = 0,
    this.fontSize = 20,
    this.fontSizeExplicit = false,
    this.useDevelopmentTypeface = true,
    this.guides = false,
    this.penMotion = true,
    this.writingSound = false,
    this.writingSoundVolume = defaultWritingSoundVolume,
    this.pageMotion = true,
    this.pageSound = false,
    this.favoriteBookIds = const [],
    this.bookDetails = const BookDetailsStyle(),
  });
  final int paperIndex, penIndex, fontIndex;
  final WritingPenPreset penPreset;
  WritingInk get ink => (pen: penPreset, color: penIndex);
  final double fontSize;
  final bool fontSizeExplicit;
  static const minFontSize = 16.0;
  static const maxFontSize = 30.0;
  final bool guides, penMotion, useDevelopmentTypeface;
  final bool pageMotion, pageSound, writingSound;
  static const defaultWritingSoundVolume = 40;
  final int writingSoundVolume;
  final List<String> favoriteBookIds;
  final BookDetailsStyle bookDetails;
  WritingStyle copy({
    int? paperIndex,
    int? penIndex,
    WritingPenPreset? penPreset,
    int? fontIndex,
    double? fontSize,
    bool? fontSizeExplicit,
    bool? useDevelopmentTypeface,
    bool? guides,
    bool? penMotion,
    bool? writingSound,
    int? writingSoundVolume,
    bool? pageMotion,
    bool? pageSound,
    List<String>? favoriteBookIds,
    BookDetailsStyle? bookDetails,
  }) => WritingStyle(
    paperIndex: paperIndex ?? this.paperIndex,
    penIndex: penIndex ?? this.penIndex,
    penPreset: penPreset ?? this.penPreset,
    fontIndex: fontIndex ?? this.fontIndex,
    fontSize: fontSize ?? this.fontSize,
    fontSizeExplicit: fontSizeExplicit ?? this.fontSizeExplicit,
    useDevelopmentTypeface:
        useDevelopmentTypeface ?? this.useDevelopmentTypeface,
    guides: guides ?? this.guides,
    penMotion: penMotion ?? this.penMotion,
    writingSound: writingSound ?? this.writingSound,
    writingSoundVolume: writingSoundVolume ?? this.writingSoundVolume,
    pageMotion: pageMotion ?? this.pageMotion,
    pageSound: pageSound ?? this.pageSound,
    favoriteBookIds: favoriteBookIds ?? this.favoriteBookIds,
    bookDetails: bookDetails ?? this.bookDetails,
  );
  Json toJson() => {
    'paperIndex': paperIndex,
    'penIndex': penIndex,
    'penPreset': penPreset.name,
    'fontIndex': fontIndex,
    'fontSize': fontSize,
    if (fontSizeExplicit) 'fontSizeExplicit': true,
    'useDevelopmentTypeface': useDevelopmentTypeface,
    'typefaceDefaultsVersion': 1,
    'guides': guides,
    'penMotion': penMotion,
    'writingSound': writingSound,
    'writingSoundVolume': writingSoundVolume,
    'pageMotion': pageMotion,
    'pageSound': pageSound,
    'favoriteBookIds': favoriteBookIds,
    'bookDetails': bookDetails.toJson(),
  };
  factory WritingStyle.fromJson(Json j) {
    final defaultsVersion = j['typefaceDefaultsVersion'];
    if (defaultsVersion != null &&
        (defaultsVersion is! int ||
            defaultsVersion < 0 ||
            defaultsVersion > 1)) {
      throw const FormatException('알 수 없는 기본 글꼴 설정 버전입니다.');
    }
    final savedTypeface = j['useDevelopmentTypeface'] as bool?;
    final savedVolume = j['writingSoundVolume'];
    if (j.containsKey('bookDetails') && j['bookDetails'] is! Json) {
      throw const FormatException('책의 디테일 설정을 확인할 수 없습니다.');
    }
    final style = WritingStyle(
      paperIndex: j['paperIndex'] as int? ?? 0,
      penIndex: j['penIndex'] as int? ?? 0,
      penPreset: WritingPenPreset.read(j['penPreset']),
      fontIndex: j['fontIndex'] as int? ?? 1,
      fontSize: (j['fontSize'] as num?)?.toDouble() ?? 20,
      fontSizeExplicit: j['fontSizeExplicit'] as bool? ?? false,
      // Apply the requested app-wide font once to existing settings. Later
      // explicit alternatives carry version 1 and survive save/reopen/sync.
      useDevelopmentTypeface: defaultsVersion == 1
          ? savedTypeface ?? true
          : true,
      guides: j['guides'] as bool? ?? false,
      penMotion: j['penMotion'] as bool? ?? true,
      writingSound: j['writingSound'] as bool? ?? false,
      writingSoundVolume: savedVolume is int
          ? savedVolume.clamp(0, 100)
          : defaultWritingSoundVolume,
      pageMotion: j['pageMotion'] as bool? ?? true,
      pageSound: j['pageSound'] as bool? ?? false,
      favoriteBookIds: List<String>.from(j['favoriteBookIds'] as List? ?? []),
      bookDetails: BookDetailsStyle.fromJson(j['bookDetails'] as Json? ?? {}),
    );
    if (style.paperIndex < 0 ||
        style.paperIndex > 3 ||
        style.penIndex < 0 ||
        style.penIndex > 2 ||
        style.fontIndex < 0 ||
        style.fontIndex > 2 ||
        !style.fontSize.isFinite ||
        style.fontSize < minFontSize ||
        style.fontSize > maxFontSize) {
      throw const FormatException('알 수 없는 쓰기 도구 설정입니다.');
    }
    return style;
  }
}

class SyncMetadata {
  const SyncMetadata({
    this.accountId,
    this.revision = 0,
    this.baseline,
    this.lastSyncedAt,
    this.legacyImported = false,
    this.positionDirty = true,
  });
  final String? accountId, lastSyncedAt;
  final int revision;
  final Json? baseline;
  final bool legacyImported, positionDirty;
  SyncMetadata copy({bool? positionDirty}) => SyncMetadata(
    accountId: accountId,
    revision: revision,
    baseline: baseline,
    lastSyncedAt: lastSyncedAt,
    legacyImported: legacyImported,
    positionDirty: positionDirty ?? this.positionDirty,
  );
  Json toJson() => {
    'accountId': accountId,
    'revision': revision,
    'baseline': baseline,
    'lastSyncedAt': lastSyncedAt,
    'legacyImported': legacyImported,
    'positionDirty': positionDirty,
  };
  factory SyncMetadata.fromJson(Json j) {
    final value = SyncMetadata(
      accountId: j['accountId'] as String?,
      revision: j['revision'] as int? ?? 0,
      baseline: j['baseline'] as Json?,
      lastSyncedAt: j['lastSyncedAt'] as String?,
      legacyImported: j['legacyImported'] as bool? ?? false,
      positionDirty: j['positionDirty'] as bool? ?? true,
    );
    if (value.revision < 0 || (value.baseline?.containsKey('sync') ?? false)) {
      throw const FormatException('동기화 정보를 확인할 수 없습니다.');
    }
    return value;
  }
}

typedef OriginalRemoval = ({String ownerId, String originalId, bool book});

List<OriginalRemoval> readOriginalRemovals(Object? values) => [
  for (final value in (values as List? ?? const []))
    if (value case [final bool book, final String owner, final String original])
      (ownerId: owner, originalId: original, book: book)
    else
      throw const FormatException('잘못된 원문 삭제 기록'),
];

List<List<Object>> originalRemovalsJson(List<OriginalRemoval> values) => [
  for (final item in values) [item.book, item.ownerId, item.originalId],
];

class Library {
  static const storageVersion = 1;
  const Library({
    this.books = const [],
    this.noteSchedules = const [],
    this.sourceBooks = const [],
    this.worksShelfOrder = const [],
    this.records = const [],
    this.pages = const [],
    this.trashedPages = const [],
    this.purgedPageIds = const [],
    this.originalRemovals = const [],
    this.activePageId,
    this.firstTranscriptionPageId,
    this.bookPositions = const {},
    this.writing = false,
    this.style = const WritingStyle(),
    this.sync = const SyncMetadata(),
    this.lastBackupAt,
  });
  final List<Book> books;
  final List<NoteSchedule> noteSchedules;
  List<Book> get visibleBooks =>
      books.where((book) => !book.isTrashed).toList();
  List<Book> get trashedBooks => books.where((book) => book.isTrashed).toList();
  List<Book> get recentlyModifiedBooks {
    final recordBooks = {
      for (final record in records) record.id: record.bookId,
    };
    final dates = <String, int>{};
    for (final page in pages) {
      final bookId = recordBooks[page.recordId];
      final date = DateTime.tryParse(
        page.writtenOn ?? '',
      )?.millisecondsSinceEpoch;
      if (bookId != null && date != null && date > (dates[bookId] ?? 0)) {
        dates[bookId] = date;
      }
    }
    final order = {for (final (index, book) in books.indexed) book.id: index};
    int time(Book book) =>
        book.modifiedAt > 0 ? book.modifiedAt : dates[book.id] ?? 0;
    return visibleBooks..sort((a, b) {
      final timeOrder = time(b).compareTo(time(a));
      return timeOrder == 0 ? order[b.id]!.compareTo(order[a.id]!) : timeOrder;
    });
  }

  final List<ShelfSourceBook> sourceBooks;
  final List<String> worksShelfOrder;
  final List<WritingRecord> records;
  final List<WritingPage> pages, trashedPages;
  final List<String> purgedPageIds;
  final List<OriginalRemoval> originalRemovals;
  final String? activePageId, firstTranscriptionPageId;
  final Map<String, String> bookPositions;
  final bool writing;
  final WritingStyle style;
  final SyncMetadata sync;
  final DateTime? lastBackupAt;
  WritingPage? get activePage =>
      pages.where((p) => p.id == activePageId).firstOrNull;
  WritingRecord? get activeRecord =>
      records.where((r) => r.id == activePage?.recordId).firstOrNull;
  Book? get activeBook =>
      books.where((b) => b.id == activeRecord?.bookId).firstOrNull;
  Book? bookForRecord(String recordId) {
    final bookId = records
        .where((record) => record.id == recordId)
        .firstOrNull
        ?.bookId;
    return books.where((book) => book.id == bookId).firstOrNull;
  }

  WritingInk inkForRecord(String recordId) =>
      bookForRecord(recordId)?.writingTools.applyTo(style).ink ?? style.ink;

  Library rememberPageInk(
    bool Function(Book?) shouldRemember, {
    String? recordId,
  }) {
    final byBook = {for (final book in books) book.id: book};
    final byRecord = {
      for (final record in records) record.id: byBook[record.bookId],
    };
    WritingPage remember(WritingPage page) {
      final book = byRecord[page.recordId];
      if ((recordId != null && page.recordId != recordId) ||
          !shouldRemember(book)) {
        return page;
      }
      return page.rememberInk(
        book?.writingTools.applyTo(style).ink ?? style.ink,
      );
    }

    return copy(
      pages: pages.map(remember).toList(),
      trashedPages: trashedPages.map(remember).toList(),
    );
  }

  List<WritingPage> volumePages({String? bookId, String? recordId}) {
    final recordIds = bookId == null
        ? [?recordId]
        : records.where((record) => record.bookId == bookId).map((r) => r.id);
    final byRecord = {for (final id in recordIds) id: <WritingPage>[]};
    for (final page in pages) {
      byRecord[page.recordId]?.add(page);
    }
    return [
      for (final group in byRecord.values)
        ...(group..sort((a, b) => a.number.compareTo(b.number))),
    ];
  }

  Library copy({
    List<Book>? books,
    List<NoteSchedule>? noteSchedules,
    List<ShelfSourceBook>? sourceBooks,
    List<String>? worksShelfOrder,
    List<WritingRecord>? records,
    List<WritingPage>? pages,
    List<WritingPage>? trashedPages,
    List<String>? purgedPageIds,
    List<OriginalRemoval>? originalRemovals,
    String? activePageId,
    String? firstTranscriptionPageId,
    Map<String, String>? bookPositions,
    bool? writing,
    WritingStyle? style,
    SyncMetadata? sync,
    DateTime? lastBackupAt,
    bool clearActive = false,
  }) => Library(
    books: books ?? this.books,
    noteSchedules: purgedPageIds == null
        ? noteSchedules ?? this.noteSchedules
        : (noteSchedules ?? this.noteSchedules)
              .where((entry) => !purgedPageIds.contains(entry.pageId))
              .toList(),
    sourceBooks: sourceBooks ?? this.sourceBooks,
    worksShelfOrder: worksShelfOrder ?? this.worksShelfOrder,
    records: records ?? this.records,
    pages: pages ?? this.pages,
    trashedPages: trashedPages ?? this.trashedPages,
    purgedPageIds: purgedPageIds ?? this.purgedPageIds,
    originalRemovals: originalRemovals ?? this.originalRemovals,
    activePageId: clearActive ? null : activePageId ?? this.activePageId,
    firstTranscriptionPageId:
        firstTranscriptionPageId ?? this.firstTranscriptionPageId,
    bookPositions: bookPositions ?? this.bookPositions,
    writing: writing ?? this.writing,
    style: style ?? this.style,
    sync: sync ?? this.sync,
    lastBackupAt: lastBackupAt ?? this.lastBackupAt,
  );
  Json toJson() => {
    'version': storageVersion,
    'sync': sync.toJson(),
    if (lastBackupAt != null) 'lastBackupAt': lastBackupAt!.toIso8601String(),
    'style': style.toJson(),
    'books': books.map((b) => b.toJson()).toList(),
    if (noteSchedules.isNotEmpty)
      'noteSchedules': noteSchedules.map((e) => e.toJson()).toList(),
    if (sourceBooks.isNotEmpty)
      'sourceBooks': sourceBooks.map((book) => book.toJson()).toList(),
    if (worksShelfOrder.isNotEmpty) 'worksShelfOrder': worksShelfOrder,
    'records': records.map((r) => r.toJson()).toList(),
    'pages': pages.map((p) => p.toJson()).toList(),
    if (trashedPages.isNotEmpty)
      'trashedPages': trashedPages.map((page) => page.toJson()).toList(),
    if (purgedPageIds.isNotEmpty) 'purgedPageIds': purgedPageIds,
    if (originalRemovals.isNotEmpty)
      'originalRemovals': originalRemovalsJson(originalRemovals),
    'activePageId': activePageId,
    if (firstTranscriptionPageId != null)
      'firstTranscriptionPageId': firstTranscriptionPageId,
    if (bookPositions.isNotEmpty) 'bookPositions': bookPositions,
    'writing': writing,
  };
  Json toCloudJson() => toJson()
    ..remove('sync')
    ..remove('lastBackupAt')
    ..remove('sourceBooks')
    ..remove('worksShelfOrder');
  String encode() => jsonEncode(toJson());
  factory Library.decode(String raw) {
    final j = migrateVersionedJson(
      jsonDecode(raw),
      currentVersion: storageVersion,
      error: '지원하지 않는 저장 버전입니다.',
    );
    final result = Library(
      books: (j['books'] as List).map((v) => Book.fromJson(v as Json)).toList(),
      noteSchedules: NoteSchedule.read(j['noteSchedules']),
      sourceBooks: ShelfSourceBook.read(j['sourceBooks']),
      worksShelfOrder: List<String>.from(j['worksShelfOrder'] as List? ?? []),
      records: (j['records'] as List)
          .map((v) => WritingRecord.fromJson(v as Json))
          .toList(),
      pages: (j['pages'] as List)
          .map((v) => WritingPage.fromJson(v as Json))
          .toList(),
      trashedPages: (j['trashedPages'] as List? ?? [])
          .map((page) => WritingPage.fromJson(page as Json))
          .toList(),
      purgedPageIds: List<String>.from(j['purgedPageIds'] as List? ?? []),
      originalRemovals: readOriginalRemovals(j['originalRemovals']),
      activePageId: j['activePageId'] as String?,
      firstTranscriptionPageId: j['firstTranscriptionPageId'] as String?,
      bookPositions: Map<String, String>.from(
        j['bookPositions'] as Json? ?? {},
      ),
      writing: j['writing'] as bool,
      style: WritingStyle.fromJson(j['style'] as Json? ?? {}),
      sync: SyncMetadata.fromJson(j['sync'] as Json? ?? {}),
      lastBackupAt: DateTime.tryParse(j['lastBackupAt'] as String? ?? ''),
    ).reconcileBookTrash();
    result.validate();
    return result;
  }
  Map<String, String> validBookPositions(Map<String, String> positions) {
    if (positions.isEmpty) return const {};
    final bookIds = books.map((book) => book.id).toSet();
    final recordBooks = {
      for (final record in records) record.id: record.bookId,
    };
    final pageBooks = {
      for (final page in pages) page.id: recordBooks[page.recordId],
    };
    return {
      for (final entry in positions.entries)
        if (bookIds.contains(entry.key) && pageBooks[entry.value] == entry.key)
          entry.key: entry.value,
    };
  }

  Library rememberActiveBookPosition() {
    final bookId = activeRecord?.bookId;
    if (bookId == null || bookPositions[bookId] == activePageId) return this;
    return copy(bookPositions: {...bookPositions, bookId: activePageId!});
  }

  /// Preserve concurrently added or edited pages when a book is in the trash.
  Library reconcileBookTrash() {
    final deleted = trashedBooks.map((book) => book.id).toSet();
    if (deleted.isEmpty) return this;
    final recordBooks = {
      for (final record in records) record.id: record.bookId,
    };
    final moved = pages
        .where((page) => deleted.contains(recordBooks[page.recordId]))
        .toList();
    if (moved.isEmpty) return this;
    final movedIds = moved.map((page) => page.id).toSet();
    final activeMoved = movedIds.contains(activePageId);
    final next = copy(
      books: [
        for (final book in books)
          if (book.isTrashed)
            book.copy(
              trashedPageIds: [
                ...{
                  ...book.trashedPageIds!,
                  for (final page in moved)
                    if (recordBooks[page.recordId] == book.id) page.id,
                },
              ],
            )
          else
            book,
      ],
      pages: pages.where((page) => !movedIds.contains(page.id)).toList(),
      trashedPages: [...moved, ...trashedPages],
      clearActive: activeMoved,
      writing: activeMoved ? false : null,
    );
    return next.copy(
      bookPositions: next.validBookPositions(next.bookPositions),
    );
  }

  void validate() {
    style.bookDetails.validate();
    if (!style.fontSize.isFinite ||
        style.fontSize < WritingStyle.minFontSize ||
        style.fontSize > WritingStyle.maxFontSize) {
      throw const FormatException('알 수 없는 글자 크기입니다.');
    }
    for (final book in books) {
      if (!book.writingTools.isValid) {
        throw const FormatException('책의 쓰기 도구 설정을 확인할 수 없습니다.');
      }
      for (final choice in book.detailOverrides.values) {
        choice.validate();
      }
    }
    final bookIds = books.map((b) => b.id).toSet();
    final recordIds = records.map((r) => r.id).toSet();
    final deletedBookIds = trashedBooks.map((book) => book.id).toSet();
    final deletedRecordIds = records
        .where((record) => deletedBookIds.contains(record.bookId))
        .map((record) => record.id)
        .toSet();
    final pageIds = pages.map((p) => p.id).toSet();
    final allPages = [...pages, ...trashedPages];
    final allIds = allPages.map((page) => page.id).toSet();
    final purged = purgedPageIds.toSet();
    if (noteSchedules.map((entry) => entry.id).toSet().length !=
            noteSchedules.length ||
        noteSchedules.any(
          (entry) =>
              !entry.isValid ||
              (!allIds.contains(entry.pageId) &&
                  !purged.contains(entry.pageId)),
        )) {
      throw const FormatException('일정 기록을 확인할 수 없습니다.');
    }
    final numbers = allPages.map((p) => '${p.recordId}::${p.number}').toSet();
    if (pages.any((page) => deletedRecordIds.contains(page.recordId)) ||
        bookIds.length != books.length ||
        sourceBooks.map((book) => book.key).toSet().length !=
            sourceBooks.length ||
        sourceBooks.any((book) => !book.isValid || bookIds.contains(book.id)) ||
        worksShelfOrder.toSet().length != worksShelfOrder.length ||
        worksShelfOrder.any((key) => key.isEmpty || key.length > 250) ||
        recordIds.length != records.length ||
        allIds.length != allPages.length ||
        numbers.length != allPages.length ||
        purged.length != purgedPageIds.length ||
        originalRemovals.toSet().length != originalRemovals.length ||
        originalRemovals.any(
          (entry) => entry.originalId.isEmpty || entry.originalId.length > 250,
        ) ||
        purged.any(
          (id) => id.isEmpty || id.length > 250 || allIds.contains(id),
        ) ||
        books.any(
          (b) =>
              b.owner.length > 80 ||
              b.modifiedAt < 0 ||
              !RegisteredOriginal.validList(b.originals) ||
              (b.trashedPageIds?.any((id) => id.isEmpty || id.length > 250) ??
                  false) ||
              (b.trashedPageIds?.toSet().length != b.trashedPageIds?.length),
        ) ||
        records.any(
          (r) =>
              r.sourceParagraph < 0 ||
              !RegisteredOriginal.validList(r.originals) ||
              (r.bookId != null && !bookIds.contains(r.bookId)),
        ) ||
        allPages.any(
          (p) =>
              !recordIds.contains(p.recordId) ||
              p.number < 1 ||
              (p.originalSlip != null &&
                  !RegisteredOriginal.validList([p.originalSlip!])) ||
              (p.notebookPhoto != null && !p.notebookPhoto!.isValid) ||
              p.handwriting.any((sample) => !sample.isValid) ||
              p.handwriting.map((sample) => sample.id).toSet().length !=
                  p.handwriting.length ||
              p.originalCitations.any(
                (item) => item.trim().isEmpty || item.length > 500,
              ) ||
              (p.guidedOriginalId != null &&
                  (p.guidedOriginalId!.isEmpty ||
                      p.guidedOriginalId!.length > 250)) ||
              !p.scroll.isFinite ||
              p.scroll < 0 ||
              (p.writtenOn != null &&
                  (DateTime.tryParse(p.writtenOn!) == null ||
                      !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(p.writtenOn!) ||
                      DateTime.parse(
                            p.writtenOn!,
                          ).toIso8601String().substring(0, 10) !=
                          p.writtenOn)) ||
              p.passages.map((entry) => entry.id).toSet().length !=
                  p.passages.length ||
              p.passages.any(
                (entry) =>
                    entry.id.isEmpty ||
                    entry.id.length > 250 ||
                    (entry.original != null &&
                        (!entry.attached ||
                            !RegisteredOriginal.validList([
                              entry.original!,
                            ]))) ||
                    entry.start < 0 ||
                    entry.start > p.text.length ||
                    entry.citation.length > 500 ||
                    entry.paragraph < 0 ||
                    entry.sourceOffset < 0 ||
                    entry.sourceOffset > entry.source.length ||
                    switch (entry.resume) {
                      final point? =>
                        point.writing < entry.start ||
                            point.writing > p.text.length ||
                            point.source < 0 ||
                            point.source >=
                                (entry.original?.text ?? entry.source)
                                    .trimLeft()
                                    .length,
                      null => false,
                    },
              ) ||
              (p.inkRuns.isNotEmpty &&
                  !WritingInkRun.covers(p.text, p.inkRuns)) ||
              p.pencilMarks.any(
                (m) => m.start < 0 || m.end <= m.start || m.end > p.text.length,
              ),
        ) ||
        validBookPositions(bookPositions).length != bookPositions.length ||
        (activePageId != null && !pageIds.contains(activePageId)) ||
        (writing && activePage == null)) {
      throw const FormatException('저장된 기록의 구조를 확인할 수 없습니다.');
    }
  }
}
