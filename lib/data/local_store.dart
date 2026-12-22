import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Cihaz üzerinde JSON saklayan küçük anahtar-değer deposu.
///
/// Uygulama "önce yerel" (offline-first) çalışır: veriler önce cihazda
/// tutulur. Bulut senkronizasyonu (Firebase) repository katmanının arkasına
/// eklenebilir, ekranlar bundan etkilenmez.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  Map<String, dynamic>? readMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  List<Map<String, dynamic>> readList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> writeJson(String key, Object value) =>
      _prefs.setString(key, jsonEncode(value));

  String? readString(String key) => _prefs.getString(key);

  Future<void> writeString(String key, String value) =>
      _prefs.setString(key, value);

  Future<void> remove(String key) => _prefs.remove(key);

  Iterable<String> keysWithPrefix(String prefix) =>
      _prefs.getKeys().where((k) => k.startsWith(prefix));

  /// Belirli bir ön ekle başlayan tüm anahtarları siler (hesap silme).
  Future<void> removePrefix(String prefix) async {
    for (final key
        in _prefs.getKeys().where((k) => k.startsWith(prefix)).toList()) {
      await _prefs.remove(key);
    }
  }
}
