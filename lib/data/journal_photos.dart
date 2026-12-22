import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'local_store.dart';

/// Günlük fotoğraflarının saklanma sözleşmesi. Fotoğraflar kullanıcının
/// kendi alanında, yalnızca bu cihazda durur.
abstract interface class PhotoStore {
  /// Tarayıcıda dosya sistemi olmadığından anahtar-değer deposu kullanılır.
  factory PhotoStore.forPlatform(LocalStore store, String userId) =>
      kIsWeb ? PrefsPhotoStore(store, userId) : FilePhotoStore(userId);

  /// Fotoğrafı saklar ve adını döndürür.
  Future<String> save(Uint8List bytes);
  Future<Uint8List?> read(String name);
  Future<void> delete(String name);

  /// Kullanıcının tüm fotoğraflarını siler (hesap silme).
  Future<void> clear();
}

class FilePhotoStore implements PhotoStore {
  FilePhotoStore(this.userId);

  final String userId;

  Future<Directory> _dir() async => Directory(
    '${(await getApplicationDocumentsDirectory()).path}/journal_photos/$userId',
  );

  Future<File> _file(String name) async => File('${(await _dir()).path}/$name');

  @override
  Future<String> save(Uint8List bytes) async {
    final name = '${const Uuid().v4()}.jpg';
    await (await _dir()).create(recursive: true);
    await (await _file(name)).writeAsBytes(bytes, flush: true);
    return name;
  }

  @override
  Future<Uint8List?> read(String name) async {
    try {
      return await (await _file(name)).readAsBytes();
    } catch (e) {
      debugPrint('Fotoğraf okunamadı: $e');
      return null;
    }
  }

  @override
  Future<void> delete(String name) async {
    try {
      await (await _file(name)).delete();
    } catch (e) {
      debugPrint('Fotoğraf silinemedi: $e');
    }
  }

  @override
  Future<void> clear() async {
    try {
      final dir = await _dir();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (e) {
      debugPrint('Fotoğraflar silinemedi: $e');
    }
  }
}

class PrefsPhotoStore implements PhotoStore {
  PrefsPhotoStore(this._store, String userId) : _prefix = 'u.$userId.photo.';

  final LocalStore _store;
  final String _prefix;

  @override
  Future<String> save(Uint8List bytes) async {
    final name = '${const Uuid().v4()}.jpg';
    await _store.writeString('$_prefix$name', base64Encode(bytes));
    return name;
  }

  @override
  Future<Uint8List?> read(String name) async {
    final raw = _store.readString('$_prefix$name');
    return raw == null ? null : base64Decode(raw);
  }

  @override
  Future<void> delete(String name) => _store.remove('$_prefix$name');

  @override
  Future<void> clear() => _store.removePrefix(_prefix);
}
