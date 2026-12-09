import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:writing_human/source/catalog_work_edition.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/export_catalog_editions.dart <output.json>',
    );
    exitCode = 64;
    return;
  }

  final files = <String, Map<String, Object>>{};
  Map<String, Object> describe(String path, [List<int>? bytes]) =>
      files.putIfAbsent(path, () {
        final data = bytes ?? File(path).readAsBytesSync();
        return {
          'path': path,
          'bytes': data.length,
          'sha256': sha256.convert(data).toString(),
        };
      });

  final works = <String, Object>{};
  for (final key in CatalogWorkEdition.bundledWorkKeys) {
    final editions = <Map<String, Object>>[];
    for (final edition in [
      CatalogWorkEdition.original(key)!,
      ?CatalogWorkEdition.translation(key),
    ]) {
      final parts = <Map<String, Object>>[];
      for (final part in edition.parts) {
        final bytes = File(part.bundledAsset).readAsBytesSync();
        final chapters = part.decode(utf8.decode(bytes));
        final artwork = <Map<String, Object>>[
          for (final (index, chapter) in chapters.indexed)
            for (final entry in chapter.illustrations.entries)
              {
                'chapter': index,
                'paragraph': entry.key,
                'image': describe(entry.value),
              },
        ];
        parts.add({
          'key': part.key,
          'text': describe(part.bundledAsset, bytes),
          if (artwork.isNotEmpty) 'illustrations': artwork,
        });
      }
      final metadata = <String, Object>{
        'key': edition.key,
        'kind': edition.kind.name,
        'citation': edition.citation,
        'source': edition.source.toString(),
        'bookmarkKey': edition.bookmarkKey.toString(),
        'license': ?edition.license?.toString(),
        'languageLabel': ?edition.language,
        if (edition.otherVolumes.isNotEmpty)
          'otherVolumes': [
            for (final (label, uri) in edition.otherVolumes)
              {'label': label, 'url': uri.toString()},
          ],
        'parts': parts,
      };
      editions.add({
        ...metadata,
        'revision': sha256
            .convert(utf8.encode(jsonEncode(metadata)))
            .toString(),
      });
    }
    works[key] = {
      'initialEdition': CatalogWorkEdition.prefersTranslation(key)
          ? '$key/ko'
          : '$key/original',
      'editions': editions,
    };
  }
  final manifest = const JsonEncoder.withIndent('  ').convert({
    'schemaVersion': CatalogWorkEdition.schemaVersion,
    'works': works,
  });
  File(args.single).writeAsStringSync('$manifest\n');
}
