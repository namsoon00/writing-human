import 'package:web/web.dart' as web;

String _storageKey(String key) => 'writing-human.catalog-bookmarks.v1.$key';

Future<String?> readBookmark(String key) async =>
    web.window.localStorage.getItem(_storageKey(key));

Future<void> writeBookmark(String key, String data) async =>
    web.window.localStorage.setItem(_storageKey(key), data);
