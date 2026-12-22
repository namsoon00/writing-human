import 'versioned_json.dart';

const backupFormatName = 'writing-human-backup';
const currentBackupFormatVersion = 2;

Map<String, dynamic> migrateBackupEnvelope(Object? value) {
  if (value is! Map<String, dynamic> || value['format'] != backupFormatName) {
    throw const FormatException('Invalid backup format');
  }
  return migrateVersionedJson(
    value,
    currentVersion: currentBackupFormatVersion,
    migrations: const {1: _v1ToV2},
    error: 'Unsupported backup version',
  );
}

void _v1ToV2(Map<String, dynamic> snapshot) {
  // V2 adds optional bookmarks and cafe state. Absence must stay absent in
  // a V1 file: empty replacements would misrepresent what was backed up.
}
