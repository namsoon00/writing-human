import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'catalog_text_revisions.dart';
import 'catalog_bookmark_native.dart'
    if (dart.library.js_interop) 'catalog_bookmark_web.dart'
    as platform;

/// An offset into a chapter stays useful when the text wraps into different pages.
typedef CatalogBookmark = ({int chapter, int offset, double fontSize});

class CatalogBookmarkStore {
  const CatalogBookmarkStore();

  static final _pending = <String, Future<void>>{};

  String _key(Uri edition) =>
      sha256.convert(utf8.encode('$edition')).toString();

  Future<String?> _read(String key) async {
    await _pending[key]?.catchError((Object _) {});
    return platform.readBookmark(key);
  }

  Future<CatalogBookmark?> load(Uri edition) async {
    final raw = await _read(_key(edition));
    if (raw == null) return null;
    final value = jsonDecode(raw);
    if (value case {
      'chapter': final int chapter,
      'offset': final int offset,
      'fontSize': final num fontSize,
    } when chapter >= 0 && offset >= 0 && fontSize.isFinite) {
      return (chapter: chapter, offset: offset, fontSize: fontSize.toDouble());
    }
    throw const FormatException('Invalid catalog bookmark');
  }

  Future<CatalogBookmark?> loadPosition(
    Uri edition,
    CatalogTextRevisions revisions,
  ) async {
    for (var version = revisions.currentVersion; version >= 1; version--) {
      final previous = await load(revisions.positionKey(edition, version));
      if (previous == null) continue;
      return (
        chapter: previous.chapter,
        offset: revisions.migrateOffset(
          previous.offset,
          chapter: previous.chapter,
          from: version,
        ),
        fontSize: previous.fontSize,
      );
    }
    return null;
  }

  Future<void> save(Uri edition, CatalogBookmark bookmark) => _write(
    _key(edition),
    jsonEncode({
      'chapter': bookmark.chapter,
      'offset': bookmark.offset,
      'fontSize': bookmark.fontSize,
    }),
  );

  Future<({String workKey, String edition})?> loadRecentWork() async {
    final raw = await _read('recent-work');
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data case {
      'workKey': final String workKey,
      'edition': final String edition,
    }) {
      return (workKey: workKey, edition: edition);
    }
    throw const FormatException('Invalid recent work');
  }

  Future<void> saveRecentWork(String key, Uri edition) => _write(
    'recent-work',
    jsonEncode({'workKey': key, 'edition': edition.toString()}),
  );

  Future<bool> loadHangulReading(Uri edition) async {
    final raw = await _read('hangul-${_key(edition)}');
    return switch (raw) {
      null || 'false' => false,
      'true' => true,
      _ => throw const FormatException('Invalid Hangul reading preference'),
    };
  }

  Future<void> saveHangulReading(Uri edition, bool showReading) =>
      _write('hangul-${_key(edition)}', jsonEncode(showReading));

  String _originalKey(String text, String citation) =>
      'cafe-original-${sha256.convert(utf8.encode(jsonEncode([citation, text])))}';

  Future<int?> loadCafeOriginalOffset(String text, String citation) async {
    final raw = await _read(_originalKey(text, citation));
    if (raw == null) return null;
    final offset = int.tryParse(raw);
    if (offset == null || offset < 0 || offset > text.length) {
      throw const FormatException('Invalid café original bookmark');
    }
    return offset;
  }

  Future<void> saveCafeOriginalOffset(
    String text,
    String citation,
    int offset,
  ) => _write(_originalKey(text, citation), offset.toString());

  static final _editionKey = RegExp(r'^[a-f0-9]{64}$');
  static final _hangulKey = RegExp(r'^hangul-[a-f0-9]{64}$');
  static final _cafeKey = RegExp(r'^cafe-original-[a-f0-9]{64}$');

  /// Only known bookmark keys and values are portable. Never use unvalidated
  /// keys from a backup as paths in the native bookmark store.
  static Map<String, String> validateSnapshot(Map<String, String> snapshot) {
    for (final entry in snapshot.entries) {
      final key = entry.key;
      final raw = entry.value;
      if (raw.length > 16384) throw const FormatException('Invalid bookmark');
      final value = jsonDecode(raw);
      final valid = switch (key) {
        'recent-work' =>
          value is Map &&
              value['workKey'] is String &&
              value['edition'] is String,
        _ when _editionKey.hasMatch(key) =>
          value is Map &&
              value['chapter'] is int &&
              value['chapter'] >= 0 &&
              value['offset'] is int &&
              value['offset'] >= 0 &&
              value['fontSize'] is num &&
              value['fontSize'].isFinite,
        _ when _hangulKey.hasMatch(key) => value is bool,
        _ when _cafeKey.hasMatch(key) => value is int && value >= 0,
        _ => false,
      };
      if (!valid) throw const FormatException('Invalid bookmark');
    }
    return Map.unmodifiable(snapshot);
  }

  Future<Map<String, String>> snapshot() async {
    await Future.wait(_pending.values.toList());
    return validateSnapshot(await platform.readAllBookmarks());
  }

  /// A previously read position on the destination is kept. Missing positions
  /// are added, so retrying an interrupted restore is safe.
  Future<void> restoreSnapshot(Map<String, String> snapshot) async {
    final validated = validateSnapshot(snapshot);
    for (final entry in validated.entries) {
      if (await _read(entry.key) == null) {
        await _write(entry.key, entry.value);
      }
    }
  }

  Future<void> _write(String key, String data) async {
    final previous = _pending[key] ?? Future<void>.value();
    final write = previous
        .catchError((Object _) {})
        .then((_) => platform.writeBookmark(key, data));
    _pending[key] = write;
    try {
      await write;
    } finally {
      if (identical(_pending[key], write)) _pending.remove(key);
    }
  }
}
