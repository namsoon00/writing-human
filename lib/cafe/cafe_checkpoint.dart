import 'dart:convert';
import 'dart:math' as math;

import '../data/versioned_json.dart';

import 'cafe_camera.dart';
import 'cafe_home.dart';
import 'cafe_visit.dart';

typedef CafeNotebookVisit = ({
  String? bookId,
  String? pageId,
  CafeSentence? source,
});
typedef CafeReadingVisit = ({String key, bool original});

/// The last visit lives beside room settings and the library, in the same
/// account scope. It refers to saved pages rather than duplicating their text.
class CafeCheckpoint {
  static const storageVersion = 1;
  const CafeCheckpoint({
    required this.camera,
    required this.bodyYaw,
    required this.courtyard,
    this.seat,
    this.chair,
    this.rest,
    this.barefoot = false,
    this.trail,
    this.source,
    this.notebook,
    this.reading,
    this.recentReading,
    this.deskReader = false,
  });

  final CafeCamera camera;
  final double bodyYaw;
  final bool courtyard, barefoot, deskReader;
  final CafeSeat? seat;
  final String? chair;
  final CafeTarget? rest;
  final int? trail;
  final CafeSentence? source;
  final CafeNotebookVisit? notebook;
  final CafeReadingVisit? reading, recentReading;

  String encode() => jsonEncode({
    'version': storageVersion,
    'camera': [
      camera.position.x,
      camera.position.y,
      camera.position.z,
      camera.yaw,
      camera.pitch,
      camera.lens,
      bodyYaw,
    ],
    'courtyard': courtyard,
    if (seat != null) 'seat': seat!.name,
    if (chair != null) 'chair': chair,
    if (rest != null) 'rest': rest!.name,
    if (barefoot) 'barefoot': true,
    if (trail != null) 'trail': trail,
    if (source != null) 'source': _sentenceJson(source!),
    if (notebook case final note?)
      'notebook': {
        'book': note.bookId,
        if (note.pageId != null) 'page': note.pageId,
        if (note.source != null) 'source': _sentenceJson(note.source!),
      },
    if (reading case final book?) 'reading': _readingJson(book),
    if (recentReading case final book?) 'recentReading': _readingJson(book),
    if (deskReader) 'deskReader': true,
  });

  factory CafeCheckpoint.decode(String raw) {
    final data = migrateVersionedJson(
      jsonDecode(raw),
      currentVersion: storageVersion,
      error: 'Invalid cafe checkpoint',
    );
    final pose = data['camera'];
    if (pose is! List ||
        pose.length != 7 ||
        data['courtyard'] is! bool ||
        pose.any((value) => value is! num || !value.isFinite)) {
      throw const FormatException('Invalid cafe viewpoint');
    }
    final [x, y, z, yaw, pitch, lens, heading] = pose
        .cast<num>()
        .map((value) => value.toDouble())
        .toList();
    if ([x, y, z].any((value) => value.abs() > 100) || lens < .25 || lens > 3) {
      throw const FormatException('Invalid cafe viewpoint');
    }
    double angle(double value) => (value + math.pi) % (2 * math.pi) - math.pi;
    final note = data['notebook'];
    final trail = data['trail'];
    final bookId = note is Map ? _identifier(note['book']) : null;
    return CafeCheckpoint(
      camera: CafeCamera(
        position: CafePoint(x, y, z),
        yaw: angle(yaw),
        pitch: pitch.clamp(-.72, .65),
        lens: lens,
      ),
      bodyYaw: angle(heading),
      courtyard: data['courtyard'] as bool,
      seat: CafeSeat.values
          .where((seat) => seat.name == data['seat'])
          .firstOrNull,
      chair: _identifier(data['chair']),
      rest: const [
        CafeTarget.bench,
        CafeTarget.meditation,
        CafeTarget.trailRest,
      ].where((rest) => rest.name == data['rest']).firstOrNull,
      barefoot: data['barefoot'] == true,
      trail: trail is int && trail >= 0 && trail <= 1000 ? trail : null,
      source: _readSentence(data['source']),
      notebook:
          note is Map &&
              (bookId != null ||
                  (note.containsKey('book') && note['book'] == null))
          ? (
              bookId: bookId,
              pageId: _identifier(note['page']),
              source: _readSentence(note['source']),
            )
          : null,
      reading: _readBook(data['reading']),
      recentReading: _readBook(data['recentReading']),
      deskReader: data['deskReader'] == true,
    );
  }

  static Map<String, Object> _readingJson(CafeReadingVisit book) => {
    'key': book.key,
    'original': book.original,
  };

  static CafeReadingVisit? _readBook(Object? value) {
    if (value is! Map) return null;
    final key = _identifier(value['key']);
    return key == null ? null : (key: key, original: value['original'] == true);
  }

  static String? _identifier(Object? value) =>
      value is String && value.isNotEmpty && value.length <= 256 ? value : null;

  static List<String> _sentenceJson(CafeSentence value) => [
    value.id,
    value.topic,
    value.text,
    value.citation,
  ];

  static CafeSentence? _readSentence(Object? value) => switch (value) {
    [String id, String topic, String text, String credit]
        when text.isNotEmpty &&
            text.length <= 50000 &&
            id.length <= 256 &&
            topic.length <= 500 &&
            credit.length <= 4096 =>
      CafeSentence(id, topic, text, sourceCitation: credit),
    _ => null,
  };
}

abstract interface class CafeCheckpointStore {
  Future<CafeCheckpoint?> loadCheckpoint();
  Future<void> saveCheckpoint(CafeCheckpoint checkpoint);
}
