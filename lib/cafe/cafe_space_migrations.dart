import '../data/versioned_json.dart';
import 'cafe_atmosphere.dart';
import 'cafe_home.dart';

const currentCafeSpaceVersion = 7;

Map<String, dynamic> migrateCafeSpaceSnapshot(Object? value) =>
    migrateVersionedJson(
      value,
      currentVersion: currentCafeSpaceVersion,
      migrations: const {
        1: _v1ToV2,
        2: _v2ToV3,
        3: _v3ToV4,
        4: _v4ToV5,
        5: _v5ToV6,
        6: _v6ToV7,
      },
      error: 'Invalid room data',
    );

void _v1ToV2(Map<String, dynamic> snapshot) {
  for (final key in ['finishes', 'accents', 'states', 'lights']) {
    snapshot[key] ??= <String, dynamic>{};
  }
}

void _v2ToV3(Map<String, dynamic> snapshot) {
  snapshot['amounts'] ??= <String, dynamic>{};
  snapshot['uses'] ??= <String, dynamic>{};
}

void _v3ToV4(Map<String, dynamic> snapshot) {
  snapshot['home'] = const CafeHome().toJson();
}

void _v4ToV5(Map<String, dynamic> snapshot) {
  snapshot['atmosphere'] = const CafeAtmosphere().toJson();
}

void _v5ToV6(Map<String, dynamic> snapshot) {
  snapshot['atmosphere'] = CafeAtmosphere.read(
    snapshot['atmosphere'],
    legacy: true,
  ).toJson();
}

void _v6ToV7(Map<String, dynamic> snapshot) {
  // Weather and later room options are optional in the V7 decoder.
}
