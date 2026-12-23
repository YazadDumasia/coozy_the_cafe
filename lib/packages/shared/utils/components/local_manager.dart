import 'local_keys_enum.dart';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalManager {
  LocalManager._init() {
    SharedPreferences.getInstance().then((value) {
      _preferences = value;
      _syncBoolNotifiers();
    });
  }
  SharedPreferences? _preferences;
  final Map<
    PreferencesKeys,
    ({ValueNotifier<bool> notifier, bool defaultValue})
  >
  _boolNotifiers = {};

  static final LocalManager _instance = LocalManager._init();

  static LocalManager get instance => _instance;

  static Future preferencesInit() async {
    _instance._preferences = await SharedPreferences.getInstance();
    _instance._syncBoolNotifiers();
  }

  void _syncBoolNotifiers() {
    for (final entry in _boolNotifiers.entries) {
      final currentValue = getBoolValue(
        key: entry.key,
        defaultValue: entry.value.defaultValue,
      );
      if (entry.value.notifier.value != currentValue) {
        entry.value.notifier.value = currentValue;
      }
    }
  }

  static bool _isEdgeAiRegistryKey(String key) {
    return key.startsWith('fea_v2_') ||
        key.startsWith('model_') ||
        key == 'model_index' ||
        key == 'protected_files' ||
        key == 'external_paths' ||
        key == 'active_inference_identity' ||
        key == 'active_installation_id' ||
        key == 'installed_model_file_name' ||
        key == 'pending_copy_releases';
  }

  Future<void> _clearAppPreferencesKeepingAiWeights() async {
    final prefs = _preferences;
    if (prefs == null) return;
    final keysToRemove = prefs
        .getKeys()
        .where((key) => !_isEdgeAiRegistryKey(key))
        .toList();
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }

  Future<void> clearAll() async {
    final String? userLanguage = getLocaleKeys(
      key: PreferencesKeys.userLanguage,
    );
    // Preserve flutter_edge_ai SharedPreferences model registries so .litertlm
    // weights on disk stay discoverable and removable after data reset.
    await _clearAppPreferencesKeepingAiWeights();
    try {
      await DefaultCacheManager().emptyCache();
    } catch (_) {}
    await setLocaleKeys(key: PreferencesKeys.userLanguage, value: userLanguage);
    await setBoolValue(key: PreferencesKeys.appEnableDarkTheme, value: false);
    await setBoolValue(key: PreferencesKeys.isFirstApp, value: false);
    await setBoolValue(key: PreferencesKeys.isLoggedIn, value: false);
    await setBoolValue(key: PreferencesKeys.commonFirstTime, value: false);
    await setBoolValue(key: PreferencesKeys.appEnableDarkTheme, value: false);
    _syncBoolNotifiers();
  }

  Future<void> clearAllSaveFirst() async {
    if (_preferences != null) {
      // bool theme_flag=getBoolValue(PreferencesKeys.appEnableDarkTheme);
      final String? userLanguage = getLocaleKeys(
        key: PreferencesKeys.userLanguage,
      );
      await _clearAppPreferencesKeepingAiWeights();
      try {
        await DefaultCacheManager().emptyCache();
      } catch (_) {}
      await setLocaleKeys(
        key: PreferencesKeys.userLanguage,
        value: userLanguage,
      );
      await setBoolValue(key: PreferencesKeys.isFirstApp, value: true);
      await setBoolValue(key: PreferencesKeys.isLoggedIn, value: false);
      await setBoolValue(key: PreferencesKeys.commonFirstTime, value: false);
      await setBoolValue(key: PreferencesKeys.appEnableDarkTheme, value: false);
      _syncBoolNotifiers();
    }
  }

  Future<void> setLocaleKeys({
    required PreferencesKeys key,
    required String? value,
  }) async {
    await _preferences!.setString(key.toString(), value ?? '');
  }

  String? getLocaleKeys({required PreferencesKeys key}) =>
      _preferences?.getString(key.toString()) ?? '';

  Future<void> setIntValue({required PreferencesKeys key, int? value}) async {
    await _preferences!.setInt(key.toString(), value ?? 0);
  }

  int? getIntValue({required PreferencesKeys key}) =>
      _preferences?.getInt(key.toString());

  Future<void> setDoubleValue({
    required PreferencesKeys key,
    required double? value,
  }) async {
    await _preferences!.setDouble(key.toString(), value ?? 0.0);
  }

  double? getDoubleValue({required PreferencesKeys key}) =>
      _preferences?.getDouble(key.toString());

  Future<void> setBoolValue({
    required PreferencesKeys key,
    required bool value,
  }) async {
    await _preferences?.setBool(key.toString(), value);
    final entry = _boolNotifiers[key];
    if (entry != null && entry.notifier.value != value) {
      entry.notifier.value = value;
    }
  }

  bool getBoolValue({
    required PreferencesKeys? key,
    bool defaultValue = false,
  }) => _preferences?.getBool(key.toString()) ?? defaultValue;

  ValueListenable<bool> listenableBool({
    required PreferencesKeys key,
    bool defaultValue = false,
  }) {
    final currentValue = getBoolValue(key: key, defaultValue: defaultValue);
    final entry = _boolNotifiers.putIfAbsent(
      key,
      () => (
        notifier: ValueNotifier<bool>(currentValue),
        defaultValue: defaultValue,
      ),
    );
    if (entry.notifier.value != currentValue) {
      entry.notifier.value = currentValue;
    }
    return entry.notifier;
  }

  Future<void> setStringList({
    required PreferencesKeys key,
    required List<String> value,
  }) async {
    await _preferences!.setStringList(key.toString(), value);
  }

  List<String>? getStringList({required PreferencesKeys key}) =>
      _preferences?.getStringList(key.toString());

  bool get isLoggedIn => getBoolValue(key: PreferencesKeys.isLoggedIn);

  set isLoggedIn(bool value) =>
      setBoolValue(key: PreferencesKeys.isLoggedIn, value: value);
}

//await LocalManager.instance.setLocaleKeys(
//   key: PreferencesKeys.USER_NAME,
//   value: "John Doe",
// );
