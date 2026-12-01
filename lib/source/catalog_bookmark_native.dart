import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<File> _bookmarkFile(String key) async {
  final support = await getApplicationSupportDirectory();
  return File(path.join(support.path, 'catalog-bookmarks', '$key.json'));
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
