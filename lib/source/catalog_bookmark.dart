import 'dart:convert';

import 'package:crypto/crypto.dart';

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

  Future<void> save(Uri edition, CatalogBookmark bookmark) => _write(
    _key(edition),
    jsonEncode({
      'chapter': bookmark.chapter,
      'offset': bookmark.offset,
      'fontSize': bookmark.fontSize,
    }),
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
