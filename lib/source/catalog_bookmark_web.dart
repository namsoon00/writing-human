import 'package:web/web.dart' as web;

const _prefix = 'writing-human.catalog-bookmarks.v1.';
String _storageKey(String key) => '$_prefix$key';

Future<Map<String, String>> readAllBookmarks() async {
  final storage = web.window.localStorage;
  final result = <String, String>{};
  for (var index = 0; index < storage.length; index++) {
    final key = storage.key(index);
    if (key != null && key.startsWith(_prefix)) {
      final value = storage.getItem(key);
      if (value != null) result[key.substring(_prefix.length)] = value;
    }
  }
  return result;
}

Future<String?> readBookmark(String key) async =>
    web.window.localStorage.getItem(_storageKey(key));

Future<void> writeBookmark(String key, String data) async =>
    web.window.localStorage.setItem(_storageKey(key), data);
