import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Store updates and their notification preference belong to this installation.
enum StoreUpdateState { unchecked, current, available, unavailable }

class AppManagement extends ChangeNotifier {
  AppManagement({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('writing_human/app_management');

  final MethodChannel _channel;
  bool _disposed = false;
  bool _loading = false;
  bool _initialised = false;
  bool _checking = false;
  bool _installing = false;
  bool _savingAlerts = false;
  DateTime? _lastCheck;
  String? _version;
  String? _storeName;
  bool _alerts = false;
  bool _nativeCheck = false;
  bool _settingsError = false;
  StoreUpdateState _state = StoreUpdateState.unchecked;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  bool get loading => _loading;
  bool get ready => _initialised;
  String? get version => _version;
  String get storeName => _storeName ?? '스토어';
  bool get nativeCheck => _nativeCheck;
  bool get alerts => _alerts;
  bool get checking => _checking;
  bool get installing => _installing;
  bool get savingAlerts => _savingAlerts;
  bool get settingsError => _settingsError;
  StoreUpdateState get state => _state;
  bool get showAlert => _alerts && _state == StoreUpdateState.available;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> refreshOnResume() async {
    if (!supported || _disposed || _loading) return;
    if (!_initialised) {
      _loading = true;
      try {
        final info = await _channel.invokeMapMethod<String, dynamic>('info');
        if (info == null || _disposed) return;
        final name = info['version'] as String?;
        final build = info['build'] as String?;
        if (name != null && name.isNotEmpty) {
          _version = build == null || build.isEmpty ? name : '$name ($build)';
        }
        _storeName = info['storeName'] as String?;
        _nativeCheck = info['nativeCheck'] == true;
        _alerts = info['alerts'] == true;
        _initialised = true;
      } on PlatformException {
        // A store failure must never prevent the library from opening.
      } on MissingPluginException {
        // Web previews and embedded test hosts have no installed-app channel.
      } finally {
        _loading = false;
        _notify();
      }
    }
    if (_nativeCheck && _alerts && !_disposed) {
      final lastCheck = _lastCheck;
      if (lastCheck == null ||
          DateTime.now().difference(lastCheck) >= const Duration(minutes: 15)) {
        await checkForUpdate();
      }
    }
  }

  Future<void> checkForUpdate() async {
    if (!_nativeCheck || _checking || _installing || _disposed) return;
    _checking = true;
    _lastCheck = DateTime.now();
    _notify();
    try {
      final result = await _channel.invokeMethod<String>('checkUpdate');
      _state = switch (result) {
        'available' => StoreUpdateState.available,
        'current' => StoreUpdateState.current,
        _ => StoreUpdateState.unavailable,
      };
    } on PlatformException {
      _state = StoreUpdateState.unavailable;
    } on MissingPluginException {
      _state = StoreUpdateState.unavailable;
    } finally {
      _checking = false;
      _notify();
    }
  }

  Future<void> setAlerts(bool value) async {
    if (!_nativeCheck || _savingAlerts || _disposed || _alerts == value) return;
    _savingAlerts = true;
    _settingsError = false;
    _notify();
    try {
      await _channel.invokeMethod<void>('setAlerts', value);
      _alerts = value;
    } on PlatformException {
      _settingsError = true;
    } on MissingPluginException {
      _settingsError = true;
    } finally {
      _savingAlerts = false;
      _notify();
    }
    if (_alerts && value && !_settingsError) await checkForUpdate();
  }

  /// Only invoked after the writing controller has confirmed its pending saves.
  Future<bool> openUpdate({bool storeOnly = false}) async {
    if (_installing || _checking || _disposed) return false;
    _installing = true;
    _notify();
    try {
      final result = await _channel.invokeMethod<String>(
        storeOnly || !_nativeCheck ? 'openStore' : 'startUpdate',
      );
      if (result == 'current') {
        _state = StoreUpdateState.current;
        return true;
      }
      return result == 'started' || result == 'opened';
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } finally {
      _installing = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
