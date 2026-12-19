import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import '../models/app_user.dart';
import 'local_store.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Kimlik doğrulama sözleşmesi. Ekranlar yalnızca bu arayüzü bilir;
/// yerel uygulama ile Firebase Authentication uygulaması birbirinin yerine
/// geçebilir.
abstract interface class AuthRepository {
  AppUser? get currentUser;
  Future<AppUser?> restoreSession();
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  });
  Future<AppUser> signIn({required String email, required String password});
  Future<void> signOut();
}

/// Cihaz üzerinde çalışan kimlik doğrulama.
///
/// Şifreler asla düz metin saklanmaz: her kullanıcı için rastgele bir tuz
/// (salt) üretilir ve şifre SHA-256 ile özetlenir (hash).
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._store);

  final LocalStore _store;
  static const _usersKey = 'auth.users';
  static const _sessionKey = 'auth.session';

  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  Map<String, dynamic> _users() => _store.readMap(_usersKey) ?? {};

  @override
  Future<AppUser?> restoreSession() async {
    final email = _store.readString(_sessionKey);
    if (email == null) return null;
    final record = _users()[email];
    if (record == null) return null;
    _current = AppUser.fromJson(
      Map<String, dynamic>.from((record as Map)['user'] as Map),
    );
    return _current;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final users = _users();
    if (users.containsKey(normalized)) {
      throw const AuthException('Bu e-posta ile zaten bir hesap var.');
    }
    final salt = _randomSalt();
    final user = AppUser(
      id: const Uuid().v4(),
      name: name.trim(),
      email: normalized,
      createdAt: DateTime.now(),
    );
    users[normalized] = {
      'user': user.toJson(),
      'salt': salt,
      'hash': _hash(password, salt),
    };
    await _store.writeJson(_usersKey, users);
    await _store.writeString(_sessionKey, normalized);
    return _current = user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final record = _users()[normalized] as Map?;
    if (record == null || _hash(password, record['salt'] as String) != record['hash']) {
      // Güvenlik için hangi bilginin yanlış olduğu söylenmez.
      throw const AuthException('E-posta veya şifre hatalı.');
    }
    await _store.writeString(_sessionKey, normalized);
    return _current = AppUser.fromJson(
      Map<String, dynamic>.from(record['user'] as Map),
    );
  }

  @override
  Future<void> signOut() async {
    await _store.remove(_sessionKey);
    _current = null;
  }

  static String _randomSalt() {
    final r = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();
}
