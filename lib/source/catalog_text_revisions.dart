part 'catalog_text_revision_edits.dart';

class CatalogTextRevisions {
  const CatalogTextRevisions._(this._steps);
  const CatalogTextRevisions.none() : this._(const []);

  // Each step lists changes against the previous edition, by chapter.
  final List<Map<int, List<(int, int, int)>>> _steps;

  static CatalogTextRevisions forPart(String key) =>
      CatalogTextRevisions._(_bundledTextEdits[key] ?? const []);

  int get currentVersion => _steps.length + 1;

  // Keep the original position key readable for old installs and backups.
  Uri positionKey(Uri edition, int version) {
    if (version == 1) return edition;
    return edition.replace(
      fragment: [
        if (edition.fragment.isNotEmpty) edition.fragment,
        'body-v$version',
      ].join('/'),
    );
  }

  int migrateOffset(int offset, {required int chapter, required int from}) {
    for (final step in _steps.skip(from - 1)) {
      offset = _mapOffset(offset, step[chapter] ?? const []);
    }
    return offset;
  }

  static int _mapOffset(int offset, List<(int, int, int)> edits) {
    var shift = 0;
    for (final (start, before, after) in edits) {
      if (offset < start) break;
      if (offset < start + before) {
        return start + shift + (offset - start).clamp(0, after);
      }
      shift += after - before;
    }
    return offset + shift;
  }
}
