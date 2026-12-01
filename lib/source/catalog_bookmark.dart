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

  Future<CatalogBookmark?> load(Uri edition) async {
    final key = _key(edition);
    await _pending[key]?.catchError((Object _) {});
    final raw = await platform.readBookmark(key);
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

  Future<void> save(Uri edition, CatalogBookmark bookmark) async {
    final key = _key(edition);
    final previous = _pending[key] ?? Future<void>.value();
    final write = previous
        .catchError((Object _) {})
        .then(
          (_) => platform.writeBookmark(
            key,
            jsonEncode({
              'chapter': bookmark.chapter,
              'offset': bookmark.offset,
              'fontSize': bookmark.fontSize,
            }),
          ),
        );
    _pending[key] = write;
    try {
      await write;
    } finally {
      if (identical(_pending[key], write)) _pending.remove(key);
    }
  }
}
