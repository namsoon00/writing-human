import 'package:flutter/widgets.dart' show StringCharacters;

import '../data/model.dart';
import 'original_readings.dart';

typedef _ComparedCharacter = ({String value, int start, int end});
typedef _Anchor = (String, String, String);

typedef TranscriptionProgress = ({
  int matched,
  int total,
  int writingEnd,
  bool complete,
});

/// Finds the next part of the original to show while the writer transcribes.
/// Offsets always refer to the original UTF-16 text.
class TranscriptionComparison {
  TranscriptionComparison(RegisteredOriginal original, {int sourceOffset = 0})
    : _citation = original.citation,
      _fullText = original.text
          .substring(
            original.writingRange?.start ?? 0,
            original.writingRange?.end,
          )
          .trimLeft(),
      _startingOffset = sourceOffset;

  final String _citation;
  final String _fullText;
  final int _startingOffset;
  late final _offsetInFullText = _startingOffset.clamp(0, _fullText.length);
  late final _original = originalHangulReading(
    _fullText,
    _citation,
  ).substring(_offsetInFullText);
  late final _comparisonSource = _comparisonText(_fullText);
  late final _source = _comparedCharacters(
    _comparisonSource.substring(_offsetInFullText),
  );
  late final _total = _offsetInFullText == 0
      ? _source.length
      : _comparedCharacters(_comparisonSource).length;
  late final _anchors = _indexAnchors();
  String? _lastWritten;
  var _progress = 0;
  var _offset = 0;
  var _following = true, _complete = false;
  var _matched = 0, _writingEnd = 0;

  TranscriptionProgress progressFor(String written) {
    _compare(written);
    return (
      matched: _matched,
      total: _total,
      writingEnd: _writingEnd,
      complete: _complete,
    );
  }

  bool isComplete(String written) {
    if (_source.isEmpty) {
      return _original.trim() == written.trim() && written.trim().isNotEmpty;
    }
    if (written.length < _source.length) return false;
    final typed = _comparedCharacters(_comparisonText(written));
    if (typed.length < _source.length) return false;
    for (var i = 0; i < _source.length; i++) {
      if (typed[i].value != _source[i].value) return false;
    }
    return true;
  }

  int sourceOffsetFor(String written) {
    _compare(written);
    return _offset;
  }

  /// The visible guide follows the next letter, even across a line break.
  int nextCharacterOffsetFor(String written) {
    _compare(written);
    return _progress < _source.length ? _source[_progress].start : _offset;
  }

  String remainderFor(String written, {int composingLength = 0}) {
    _compare(written);
    if (composingLength <= 0 || !_following || _progress >= _source.length) {
      return _original.substring(_offset);
    }
    final end = (_progress + composingLength).clamp(0, _source.length);
    return end == _source.length
        ? ''
        : _original.substring(_source[end - 1].end);
  }

  static final _optionalCharacter = RegExp(
    r'^[\p{P}\p{S}\p{White_Space}]',
    unicode: true,
  );
  static final _hanjaAnnotation = RegExp(
    r'([가-힣])(\([\p{Script=Han}]+\)|（[\p{Script=Han}]+）)',
    unicode: true,
  );

  String _comparisonText(String text) {
    // Mask annotations before applying the edition's Hangul reading, so
    // comparison still returns offsets in the original and in the user's ink.
    final masked = text.replaceAllMapped(
      _hanjaAnnotation,
      (match) => match[1]! + ' ' * match[2]!.length,
    );
    return originalHangulReading(masked, _citation);
  }

  static final _paragraphBreak = RegExp(r'\r?\n[ \t]*\r?\n');
  static const _maxTypoRun = 2;

  static List<_ComparedCharacter> _comparedCharacters(String text) {
    final result = <_ComparedCharacter>[];
    var start = 0;
    for (final value in text.characters) {
      final end = start + value.length;
      if (!_optionalCharacter.hasMatch(value) && !value.endsWith('\u20e3')) {
        result.add((value: value, start: start, end: end));
      }
      start = end;
    }
    return result;
  }

  static String _formattingKey(String value) => switch (value) {
    '\r' || '\r\n' || '\u2028' || '\u2029' => '\n',
    _ => value,
  };

  int _sourcePosition(int progress, String trailingInput) {
    if (_source.isEmpty) return 0;
    if (progress == _source.length) return _original.length;
    final start = progress == 0 ? 0 : _source[progress - 1].end;
    final end = _source[progress].start;
    if (start == end || trailingInput.isEmpty) return start;
    final typedFormatting = trailingInput.characters
        .map(_formattingKey)
        .toSet();
    var offset = start;
    var matched = start;
    for (final value in _original.substring(start, end).characters) {
      offset += value.length;
      if (typedFormatting.contains(_formattingKey(value))) matched = offset;
    }
    return matched;
  }

  static _Anchor _anchorAt(List<_ComparedCharacter> text, int index) =>
      (text[index].value, text[index + 1].value, text[index + 2].value);

  Map<_Anchor, List<int>> _indexAnchors() {
    final anchors = <_Anchor, List<int>>{};
    for (var i = 0; i + 2 < _source.length; i++) {
      (anchors[_anchorAt(_source, i)] ??= []).add(i);
    }
    return anchors;
  }

  int _matchLength(List<_ComparedCharacter> typed, int input, int source) {
    var length = 0;
    while (length < 12 &&
        input + length < typed.length &&
        source + length < _source.length &&
        typed[input + length].value == _source[source + length].value) {
      length++;
    }
    return length;
  }

  int? _resumeAt(List<_ComparedCharacter> typed, int input, int source) {
    final expected = _matchLength(typed, input, source);
    if (expected >= 3 ||
        (expected > 0 &&
            input + expected == typed.length &&
            source + expected == _source.length)) {
      return source;
    }
    if (input + 2 >= typed.length) return null;

    int? match;
    var best = 2;
    for (final candidate
        in _anchors[_anchorAt(typed, input)] ?? const <int>[]) {
      if (candidate <= source) continue;
      final length = _matchLength(typed, input, candidate);
      // A few words can occur far ahead in the source as well as in a note.
      if (candidate - source >= 32 && length < 6) continue;
      final startsWord = _source[candidate].start > _source[candidate - 1].end;
      // A short ending within a word is easy to match in unrelated notes.
      if (candidate > source + 1 && !startsWord && length < 6) continue;
      if (length > best) {
        match = candidate;
        best = length;
      } else if (length == best) {
        // A repeated phrase does not establish where the writer resumed.
        match = null;
      }
    }
    return match;
  }

  static String _formattingAfter(
    String written,
    List<_ComparedCharacter> typed,
    int index,
  ) => written.substring(
    index < 0 ? 0 : typed[index].end,
    index + 1 < typed.length ? typed[index + 1].start : written.length,
  );

  void _compare(String written) {
    if (_lastWritten == written) return;
    _lastWritten = written;
    if (_source.isEmpty) return;
    final typed = _comparedCharacters(_comparisonText(written));
    var source = 0;
    var lastMatch = -1;
    var matched = 0;
    var replaced = 0;
    var following = true;

    for (
      var input = 0;
      input < typed.length && source < _source.length;
      input++
    ) {
      if (!following || typed[input].value != _source[source].value) {
        final match = _resumeAt(typed, input, source);
        if (match == null) {
          following = false;
          continue;
        }
        following = true;
        final gap = match - source;
        // A short gap with one typed character per source character is an
        // attempted transcription. Jumping ahead without typing it leaves a gap.
        if (gap <= _maxTypoRun && gap == input - lastMatch - 1) {
          replaced += gap;
        }
        source = match;
      }
      source++;
      matched++;
      lastMatch = input;
    }

    _progress = source;
    _following = following;
    final formatting = _formattingAfter(written, typed, lastMatch);
    _offset = _sourcePosition(source, formatting);
    _matched = matched;

    // A typo at the end has no later match to anchor it. Count a short final
    // attempt on the same paragraph and keep its boundary for personal notes.
    var writingMatch = lastMatch;
    final remaining = _source.length - source;
    if (lastMatch >= 0 &&
        remaining > 0 &&
        remaining <= _maxTypoRun &&
        lastMatch + remaining < typed.length &&
        !_paragraphBreak.hasMatch(
          written.substring(
            typed[lastMatch].end,
            typed[lastMatch + remaining].start,
          ),
        )) {
      replaced += remaining;
      writingMatch += remaining;
    }
    _complete = matched + replaced == _total && matched > replaced;
    if (!_complete) writingMatch = lastMatch;
    final trailing = writingMatch == lastMatch
        ? formatting
        : _formattingAfter(written, typed, writingMatch);
    _writingEnd = writingMatch < 0
        ? 0
        : typed[writingMatch].end +
              (_paragraphBreak.firstMatch(trailing)?.start ?? trailing.length);
  }
}
