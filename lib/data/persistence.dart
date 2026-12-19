/// Kalıcı depolama: ayarlar, favoriler ve son izlenenler.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/settings.dart';

abstract class KeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

class PreferencesStore implements KeyValueStore {
  PreferencesStore([SharedPreferences? prefs]) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<String?> read(String key) async => (await _instance).getString(key);

  @override
  Future<void> write(String key, String value) async {
    await (await _instance).setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await (await _instance).remove(key);
  }
}

class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? seed]) : values = {...?seed};

  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}

/// Güncelleme denetiminin kalıcı durumu: son denetim anı ve atlanan sürüm.
class UpdateState {
  const UpdateState({this.checkedAt, this.skippedVersion});

  static const none = UpdateState();

  final DateTime? checkedAt;

  /// "Bu sürümü atla" ile geçilen sürüm (`2.0.2`); yalnızca bu sürüm susturulur.
  final String? skippedVersion;

  UpdateState copyWith({DateTime? checkedAt, String? skippedVersion}) =>
      UpdateState(
        checkedAt: checkedAt ?? this.checkedAt,
        skippedVersion: skippedVersion ?? this.skippedVersion,
      );

  Map<String, dynamic> toJson() => {
    if (checkedAt != null) 'checkedAt': checkedAt!.toUtc().toIso8601String(),
    if (skippedVersion != null) 'skippedVersion': skippedVersion,
  };

  /// Bozuk ya da eksik alanlar sessizce yok sayılır.
  factory UpdateState.fromJson(Map<String, dynamic> json) {
    final raw = json['checkedAt'];
    final skipped = json['skippedVersion'];
    return UpdateState(
      checkedAt: raw is String ? DateTime.tryParse(raw)?.toLocal() : null,
      skippedVersion: skipped is String && skipped.trim().isNotEmpty
          ? skipped.trim()
          : null,
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._store);

  final KeyValueStore _store;

  static const settingsKey = 'frek-tv:settings:v2';
  static const favoritesKey = 'frek-tv:favorites:v2';
  static const recentKey = 'frek-tv:recent:v2';
  static const updateKey = 'frek-tv:update:v1';

  Future<AppSettings> loadSettings() async {
    final raw = await _store.read(settingsKey);
    if (raw == null || raw.isEmpty) return AppSettings.defaults;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return AppSettings.defaults;
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return AppSettings.defaults;
    }
  }

  Future<void> saveSettings(AppSettings settings) =>
      _store.write(settingsKey, jsonEncode(settings.toJson()));

  Future<List<String>> loadFavorites() => _loadList(favoritesKey);

  Future<void> saveFavorites(List<String> keys) => _saveList(favoritesKey, keys);

  Future<List<String>> loadRecent() => _loadList(recentKey);

  Future<void> saveRecent(List<String> keys) => _saveList(recentKey, keys);

  Future<UpdateState> loadUpdateState() async {
    final raw = await _store.read(updateKey);
    if (raw == null || raw.isEmpty) return UpdateState.none;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return UpdateState.none;
      return UpdateState.fromJson(decoded);
    } catch (_) {
      return UpdateState.none;
    }
  }

  Future<void> saveUpdateState(UpdateState state) =>
      _store.write(updateKey, jsonEncode(state.toJson()));

  Future<List<String>> _loadList(String key) async {
    final raw = await _store.read(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.whereType<String>().toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveList(String key, List<String> values) =>
      _store.write(key, jsonEncode(values));
}
