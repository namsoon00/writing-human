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
