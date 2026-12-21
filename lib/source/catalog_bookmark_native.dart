import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<Directory> _bookmarkDirectory() async {
  final support = await getApplicationSupportDirectory();
  return Directory(path.join(support.path, 'catalog-bookmarks'));
}

Future<File> _bookmarkFile(String key) async =>
    File(path.join((await _bookmarkDirectory()).path, '$key.json'));

Future<Map<String, String>> readAllBookmarks() async {
  final directory = await _bookmarkDirectory();
  if (!await directory.exists()) return {};
  final result = <String, String>{};
  await for (final entry in directory.list(followLinks: false)) {
    if (entry is File && path.extension(entry.path) == '.json') {
      result[path.basenameWithoutExtension(entry.path)] = await entry
          .readAsString();
    }
  }
  return result;
}

Future<String?> readBookmark(String key) async {
  final file = await _bookmarkFile(key);
  return await file.exists() ? file.readAsString() : null;
}

Future<void> writeBookmark(String key, String data) async {
  final file = await _bookmarkFile(key);
  await file.parent.create(recursive: true);
  final pending = File('${file.path}.tmp');
  try {
    await pending.writeAsString(data, flush: true);
    await pending.rename(file.path);
  } finally {
    if (await pending.exists()) await pending.delete();
  }
}
