import 'dart:math' as math;

enum WritingPenPreset {
  hexagonal,
  smooth,
  gel,
  fountain,
  light,
  pencil;

  static WritingPenPreset read(Object? value) =>
      values.where((pen) => pen.name == value).firstOrNull ?? hexagonal;
}

typedef WritingInk = ({WritingPenPreset pen, int color});

/// A contiguous run of letters written with the same pen and ink.
class WritingInkRun {
  const WritingInkRun(this.start, this.end, this.ink);

  final int start, end;
  final WritingInk ink;

  Map<String, Object> toJson() => {
    'start': start,
    'end': end,
    'pen': ink.pen.name,
    'color': ink.color,
  };

  factory WritingInkRun.fromJson(Map<String, dynamic> json) => WritingInkRun(
    json['start'] as int,
    json['end'] as int,
    (pen: WritingPenPreset.read(json['pen']), color: json['color'] as int),
  );

  static int _boundary(String text, int offset) =>
      offset > 0 &&
          offset < text.length &&
          (text.codeUnitAt(offset - 1) & 0xfc00) == 0xd800 &&
          (text.codeUnitAt(offset) & 0xfc00) == 0xdc00
      ? offset - 1
      : offset;

  static bool covers(String text, List<WritingInkRun> runs) {
    var end = 0;
    for (final run in runs) {
      if (run.start != end ||
          run.end <= run.start ||
          run.end > text.length ||
          _boundary(text, run.end) != run.end ||
          run.ink.color < 0 ||
          run.ink.color >= 3) {
        return false;
      }
      end = run.end;
    }
    return end == text.length;
  }

  static (int, int, int)? _anchoredEdit(
    String before,
    String after,
    int? start,
    int? end,
    int? caret,
  ) {
    if (start == null ||
        end == null ||
        caret == null ||
        start < 0 ||
        end > before.length ||
        caret < 0 ||
        caret > after.length) {
      return null;
    }
    final prefix = math.min(start, caret);
    final oldEnd = before.length - after.length + caret;
    if (oldEnd < prefix || oldEnd > before.length) return null;
    final selectionEdit = start != end && prefix == start && oldEnd == end;
    final caretEdit =
        start == end &&
        (oldEnd == start || (caret == prefix && prefix == start));
    return (selectionEdit || caretEdit) &&
            after.startsWith(before.substring(0, prefix)) &&
            after.startsWith(before.substring(oldEnd), caret)
        ? (prefix, oldEnd, caret)
        : null;
  }

  static List<WritingInkRun> afterEdit(
    String before,
    String after,
    List<WritingInkRun> runs,
    WritingInk ink, {
    int? previousStart,
    int? previousEnd,
    int? caret,
  }) {
    if (before == after) return runs;
    if (after.isEmpty) return const [];
    if (before.isEmpty || runs.isEmpty) {
      return [WritingInkRun(0, after.length, ink)];
    }

    // Anchor repeated letters to the actual caret when the input represents
    // a single replacement. IME rewrites can also start before that caret.
    final anchor = _anchoredEdit(
      before,
      after,
      previousStart,
      previousEnd,
      caret,
    );
    int prefix, oldEnd, newEnd;
    if (anchor != null) {
      (prefix, oldEnd, newEnd) = anchor;
    } else {
      prefix = 0;
      while (prefix < before.length &&
          prefix < after.length &&
          before.codeUnitAt(prefix) == after.codeUnitAt(prefix)) {
        prefix++;
      }
      oldEnd = before.length;
      newEnd = after.length;
      while (oldEnd > prefix &&
          newEnd > prefix &&
          before.codeUnitAt(oldEnd - 1) == after.codeUnitAt(newEnd - 1)) {
        oldEnd--;
        newEnd--;
      }
    }
    prefix = math.min(_boundary(before, prefix), _boundary(after, prefix));
    if (_boundary(before, oldEnd) != oldEnd ||
        _boundary(after, newEnd) != newEnd) {
      oldEnd++;
      newEnd++;
    }

    final next = <WritingInkRun>[];
    void append(int start, int end, WritingInk ink) {
      if (start >= end) return;
      final last = next.lastOrNull;
      if (last != null && last.end == start && last.ink == ink) {
        next[next.length - 1] = WritingInkRun(last.start, end, ink);
      } else {
        next.add(WritingInkRun(start, end, ink));
      }
    }

    for (final run in runs) {
      if (run.start >= prefix) break;
      append(run.start, math.min(run.end, prefix), run.ink);
    }
    append(prefix, newEnd, ink);
    final shift = newEnd - oldEnd;
    for (final run in runs) {
      if (run.end > oldEnd) {
        append(math.max(run.start, oldEnd) + shift, run.end + shift, run.ink);
      }
    }
    return next;
  }
}
