typedef JsonMigration = void Function(Map<String, dynamic> snapshot);

/// Convert an older persisted JSON envelope to the current version. Decoders
/// still validate their own fields after conversion. Unknown future versions
/// and missing migration steps fail before any data is written.
Map<String, dynamic> migrateVersionedJson(
  Object? value, {
  required int currentVersion,
  Map<int, JsonMigration> migrations = const {},
  required String error,
}) {
  if (value is! Map<String, dynamic>) throw FormatException(error);
  final storedVersion = value['version'];
  if (storedVersion is! int ||
      storedVersion < 1 ||
      storedVersion > currentVersion) {
    throw FormatException(error);
  }
  final snapshot = Map<String, dynamic>.of(value);
  for (var version = storedVersion; version < currentVersion; version++) {
    final migrate = migrations[version];
    if (migrate == null) throw FormatException(error);
    migrate(snapshot);
    snapshot['version'] = version + 1;
  }
  return snapshot;
}
