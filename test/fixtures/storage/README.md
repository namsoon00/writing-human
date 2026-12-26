# Storage compatibility fixtures

These are synthetic records created for regression testing. They contain no user records, account credentials or real private photos.

- `releases/1.0.0-1` was serialized with the source of the first TestFlight build (`13ad78ce`). Its full backup format is V1.
- `releases/97b13ffb` was serialized with the V2 backup implementation before the migration refactor. It is a development baseline, not a separate TestFlight release.
- `releases/1.0.0-7` was serialized with the shared tablet release source (`4bfe1888`). It includes a synthetic pen stroke and the text confirmed at capture time.
- `library-initial-v1.json` and `cafe-v1.json` through `cafe-v7.json` were serialized by the corresponding historical source revisions listed in `manifest.json`.
- `sqlite-schemas.json` freezes the `onCreate` SQL from the revision introducing each schema version (3–21). Schema 21 preserves the original handwriting field. Its development baseline is `releases/tablet-handwriting-schema21`. Versions 1 and 2 predate the Git import and are reconstructed from that import's upgrade statements and the existing legacy migration tests. Tests create SQLite files with these frozen statements and seed synthetic data before upgrading them.

Keep existing files and checksums intact. Append a fixture directory for each new distributed app build, even when the format version is unchanged. On the exact source checkout used for that build, run:

```sh
WRITING_HUMAN_STORAGE_FIXTURE_LABEL=1.0.0-2 flutter test tool/capture_storage_fixture_test.dart
```

Use a new release label. The capture checks that source files match the current commit, writes the backup, library, cafe and checkpoint snapshots using that checkout's serializers, and appends their version, source commit, release label and SHA-256 to `manifest.json`. When the SQLite version increases by one, the tool also captures the new database schema and appends it to the fixture. Review and commit the generated files without modifying earlier snapshots. For a new historical format or a meaningful new data field, extend the synthetic capture and the corresponding assertions. Run `flutter test test/data/storage_compatibility_test.dart` before release. The full CI suite runs these tests automatically.
