import 'dart:math' as math;

import 'package:image/image.dart' as image;

import 'source_scan.dart';

enum PhotoTextKind { printed, handwriting, uncertain }

// The printed explanation and the learner’s solution are separate roles.
enum PhotoTextRole { problem, solution, personalSolution, uncertain }

enum PhotoContentFilter {
  all,
  printed,
  handwriting,
  problem,
  solution,
  explanation,
  personalSolution,
}

/// Suggestions made from the actual OCR rows and their image pixels. The
/// original scan remains available, including rows that cannot be classified.
class PhotoContentAnalysis {
  const PhotoContentAnalysis(
    this.kinds,
    this.roles,
    this.questions,
    this.questionLabels,
  );

  final List<PhotoTextKind> kinds;
  final List<PhotoTextRole> roles;
  final List<int?> questions;
  final Map<int, String> questionLabels;

  bool get hasMixedText =>
      kinds.contains(PhotoTextKind.printed) &&
      kinds.contains(PhotoTextKind.handwriting);
  bool get hasExercise => roles.contains(PhotoTextRole.problem);

  Set<int> rowsFor(PhotoContentFilter filter, {int? question}) => {
    for (var i = 0; i < kinds.length; i++)
      if ((question == null || questions[i] == question) &&
          (switch (filter) {
            PhotoContentFilter.all => true,
            PhotoContentFilter.printed => kinds[i] == PhotoTextKind.printed,
            PhotoContentFilter.handwriting =>
              kinds[i] == PhotoTextKind.handwriting,
            PhotoContentFilter.problem => roles[i] == PhotoTextRole.problem,
            PhotoContentFilter.solution =>
              roles[i] == PhotoTextRole.solution ||
                  roles[i] == PhotoTextRole.personalSolution,
            PhotoContentFilter.explanation =>
              roles[i] == PhotoTextRole.solution,
            PhotoContentFilter.personalSolution =>
              roles[i] == PhotoTextRole.personalSolution,
          }))
        i,
  };
}

List<ScanLine> photoContentRows(SourceScan scan) => [
  for (final index in scan.pageReadingOrder) ...scan.paragraphs[index].lines,
];

/// Retain paragraph breaks and order while removing unselected rows. A gap
/// between selected rows starts a new paragraph, preventing prose reflow from
/// joining text across a removed annotation.
SourceScan selectPhotoContent(SourceScan scan, Set<int> selected) {
  final paragraphs = <ScanParagraph>[];
  var index = 0;
  for (final block in scan.pageReadingOrder) {
    var lines = <ScanLine>[];
    for (final row in scan.paragraphs[block].lines) {
      if (selected.contains(index++)) {
        lines.add(row);
      } else if (lines.isNotEmpty) {
        paragraphs.add(ScanParagraph(lines));
        lines = [];
      }
    }
    if (lines.isNotEmpty) paragraphs.add(ScanParagraph(lines));
  }
  return SourceScan(
    scan.photo,
    paragraphs,
    width: scan.width,
    height: scan.height,
    projection: scan.projection,
  );
}

final _exerciseStart = RegExp(
  r'^\s*(?:문제\s*\d*\s*[:.)]?|(?:\d{1,3}|[①-⑳])[.)번]?\s+[가-힣(])',
);
final _questionNumber = RegExp(r'^\s*(?:문제\s*)?(\d{1,3}|[①-⑳])');
final _numberedExplanation = RegExp(
  r'^\s*(?:문제\s*)?(\d{1,3}|[①-⑳])\s*[.)번:]?\s*(?:풀이|해설|정답|해답|답안)(?:\s|[:.)]|$)',
);
final _explicitQuestion = RegExp(r'^\s*(?:문제\s*\d*|\d{1,3}[.)번]\s+)');
final _standaloneQuestion = RegExp(r'^\s*(?:다음|아래|위의|주어진|물음에)');
final _explanationNumberAfter = RegExp(
  r'^\s*(?:풀이|해설|정답|해답|답안)\s*[:.)]?\s*(?:문제\s*)?(\d{1,3}|[①-⑳])\s*(?:번|[.)]\s)',
);
final _instruction = RegExp(
  r'구하|계산하|풀어|고르|고르시오|쓰시오|설명하|나타내|맞는|옳은|물음|답하|시오[.!?]?$|\?$',
);
final _solutionStart = RegExp(
  r'^\s*(?:[\[<(【]?\s*(?:풀이|해설|정답|해답|답안)\s*[\]>):】.]?|답\s*:)(?:\s|$|(?=[0-9가-힣]))',
);

/// Runs on a worker isolate. It deliberately leaves ambiguous neutral ink
/// unclassified, and does not infer handwriting merely from OCR confidence.
PhotoContentAnalysis analyzePhotoContent(SourceScan scan) {
  final rows = photoContentRows(scan);
  final decoded = image.decodeImage(scan.photo);
  final sample = decoded == null || math.max(decoded.width, decoded.height) < 32
      ? null
      : math.max(decoded.width, decoded.height) <= 1600
      ? decoded
      : image.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? 1600 : null,
          height: decoded.height > decoded.width ? 1600 : null,
        );
  final features = [for (final row in rows) _LineFeatures.read(row, sample)];
  final printCandidates = features
      .where((f) => f != null && f.neutral && f.darkness > 108 && !f.irregular)
      .cast<_LineFeatures>()
      .toList();
  final printDarkness = _median(printCandidates.map((f) => f.darkness));
  final printHeight = _median(printCandidates.map((f) => f.height));
  final kinds = <PhotoTextKind>[];
  for (final feature in features) {
    if (feature == null) {
      kinds.add(PhotoTextKind.uncertain);
      continue;
    }
    final pencil =
        printCandidates.isNotEmpty &&
        feature.neutral &&
        feature.darkness < printDarkness - 38 &&
        feature.darkness > 25;
    final larger = printHeight > 0 && feature.height > printHeight * 1.25;
    final hand =
        feature.colored && (printCandidates.isNotEmpty || feature.irregular) ||
        feature.irregular && (larger || pencil || feature.strongIrregularity) ||
        pencil &&
            (larger ||
                feature.irregular ||
                feature.darkness < printDarkness - 65);
    kinds.add(
      hand
          ? PhotoTextKind.handwriting
          : feature.neutral &&
                !feature.irregular &&
                !pencil &&
                feature.darkness > 80
          ? PhotoTextKind.printed
          : PhotoTextKind.uncertain,
    );
  }

  // Workbook pages often have intentionally wide writing spaces. Learn the
  // usual gap between neighboring OCR rows in the same photographed column,
  // rather than treating every gap of a few glyph heights as a new section.
  final gaps = <double>[];
  for (var i = 1; i < rows.length; i++) {
    final before = rows[i - 1].bounds;
    final after = rows[i].bounds;
    if (before == null || after == null || after.top <= before.bottom) continue;
    if (math.min(before.right, after.right) <=
        math.max(before.left, after.left)) {
      continue;
    }
    gaps.add(after.top - before.bottom);
  }
  final normalGap = gaps.length >= 2
      ? math.min(_median(gaps), .18)
      : (gaps.singleOrNull ?? 0.0) * .75;

  final roles = List.filled(rows.length, PhotoTextRole.uncertain);
  final questions = List<int?>.filled(rows.length, null);
  final labels = <int, String>{};
  var role = PhotoTextRole.uncertain;
  int? currentQuestion;
  ScanLine? previous;
  for (final (i, row) in rows.indexed) {
    final text = row.text.trim();
    final handwritten = kinds[i] == PhotoTextKind.handwriting;
    final numbered = _exerciseStart.hasMatch(text);
    final question =
        (numbered && (_instruction.hasMatch(text) || text.startsWith('문제'))) ||
        (currentQuestion == null &&
            _standaloneQuestion.hasMatch(text) &&
            _instruction.hasMatch(text));
    final numberedExplanation =
        _numberedExplanation.firstMatch(text) ??
        _explanationNumberAfter.firstMatch(text);
    if (numberedExplanation != null) {
      final number = numberedExplanation.group(1)!;
      final matches = labels.entries.where(
        (entry) => entry.value == '$number번',
      );
      currentQuestion = matches.length == 1 ? matches.single.key : null;
      role = handwritten
          ? PhotoTextRole.personalSolution
          : PhotoTextRole.solution;
    } else if (_solutionStart.hasMatch(text)) {
      role = handwritten
          ? PhotoTextRole.personalSolution
          : PhotoTextRole.solution;
    } else if (!handwritten &&
        (question ||
            (currentQuestion != null && _explicitQuestion.hasMatch(text)))) {
      currentQuestion = labels.length + 1;
      final number = _questionNumber.firstMatch(text)?.group(1);
      labels[currentQuestion] = number == null
          ? '문항 $currentQuestion'
          : '$number번';
      role = PhotoTextRole.problem;
    } else if (currentQuestion != null &&
        previous?.bounds != null &&
        row.bounds != null) {
      final before = previous!.bounds!;
      final current = row.bounds!;
      // A disconnected footer or column should not inherit a question.
      final gapLimit = math.max(
        math.max(current.height, before.height) * 4,
        normalGap * 1.75,
      );
      final belowInColumn =
          current.top > before.top &&
          math.min(before.right, current.right) >
              math.max(before.left, current.left);
      if ((current.top - before.bottom > gapLimit &&
              !(handwritten && belowInColumn)) ||
          current.bottom < before.top) {
        role = PhotoTextRole.uncertain;
        currentQuestion = null;
      }
    }
    roles[i] = handwritten && currentQuestion != null
        ? PhotoTextRole.personalSolution
        : role;
    questions[i] = currentQuestion;
    previous = row;
  }
  return PhotoContentAnalysis(kinds, roles, questions, labels);
}

double _median(Iterable<double> values) {
  final ordered = values.toList()..sort();
  return ordered.isEmpty ? 0 : ordered[ordered.length ~/ 2];
}

class _LineFeatures {
  const _LineFeatures(
    this.height,
    this.darkness,
    this.colored,
    this.irregular,
    this.strongIrregularity,
  );
  final double height, darkness;
  final bool colored, irregular, strongIrregularity;
  bool get neutral => !colored;

  static _LineFeatures? read(ScanLine line, image.Image? photo) {
    final bounds = line.bounds;
    if (bounds == null || photo == null || bounds.isEmpty) return null;
    final x0 = (bounds.left * photo.width).floor().clamp(0, photo.width - 1);
    final y0 = (bounds.top * photo.height).floor().clamp(0, photo.height - 1);
    final x1 = (bounds.right * photo.width).ceil().clamp(x0 + 1, photo.width);
    final y1 = (bounds.bottom * photo.height).ceil().clamp(
      y0 + 1,
      photo.height,
    );
    if (y1 - y0 < 5 || x1 - x0 < 5) return null;
    final step = math.max(1, math.sqrt((x1 - x0) * (y1 - y0) / 12000).floor());
    final levels = <double>[];
    for (var y = y0; y < y1; y += step) {
      for (var x = x0; x < x1; x += step) {
        levels.add(photo.getPixel(x, y).luminance.toDouble());
      }
    }
    levels.sort();
    final paper =
        levels[(levels.length * .87).floor().clamp(0, levels.length - 1)];
    final darkInk = <double>[];
    var colored = 0;
    for (var y = y0; y < y1; y += step) {
      for (var x = x0; x < x1; x += step) {
        final pixel = photo.getPixel(x, y);
        final contrast = paper - pixel.luminance;
        if (contrast < 24) continue;
        darkInk.add(contrast.toDouble());
        if (pixel.b > pixel.r + 20 && pixel.b > pixel.g + 10 ||
            pixel.r > pixel.g + 31 && pixel.r > pixel.b + 27 ||
            pixel.g > pixel.r + 24 && pixel.g > pixel.b + 17) {
          colored++;
        }
      }
    }
    if (darkInk.length < 8) return null;
    final words = [
      for (final word in line.words)
        if (word.bounds != null && word.text.length >= 2) word.bounds!,
    ];
    var variation = 0.0, jitter = 0.0;
    if (words.length >= 3) {
      final height = _median(words.map((b) => b.height));
      final left = words.first.center;
      final right = words.last.center;
      final slope =
          (right.dy - left.dy) / math.max((right.dx - left.dx).abs(), .001);
      for (final box in words) {
        variation += (box.height - height).abs() / height;
        jitter +=
            (box.center.dy - left.dy - slope * (box.center.dx - left.dx))
                .abs() /
            height;
      }
      variation /= words.length;
      jitter /= words.length;
    }
    return _LineFeatures(
      bounds.height,
      _median(darkInk),
      colored / darkInk.length > .35,
      variation > .17 || jitter > .13,
      variation > .28 && jitter > .16,
    );
  }
}
