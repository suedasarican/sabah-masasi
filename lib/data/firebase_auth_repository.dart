import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'auth_repository.dart';
import 'local_store.dart';
import 'social_repository.dart';

/// Firebase Authentication (e-posta/şifre) ile kimlik doğrulama. Şifreler
/// Firebase'de saklanır; Firestore'da yalnızca `users/{uid}` profili (ad)
/// tutulur. Kitaplık, günlük gibi kişisel veriler cihazda kalır.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db, this._store);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final LocalStore _store;

  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  AppUser _toAppUser(User u, {String? name}) => AppUser(
    id: u.uid,
    name: name ?? u.displayName ?? u.email?.split('@').first ?? 'Sabahçı',
    email: u.email ?? '',
    createdAt: u.metadata.creationTime ?? DateTime.now(),
  );

  @override
  Future<AppUser?> restoreSession() async {
    final user = _auth.currentUser ?? await _auth.authStateChanges().first;
    return _current = user == null ? null : _toAppUser(user);
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) => _guard(() async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    await _db.collection('users').doc(user.uid).set({
      'name': name.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    });
    return _current = _toAppUser(user, name: name.trim());
  });

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return _current = _toAppUser(cred.user!);
      });

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _current = null;
  }

  @override
  Future<void> verifyPassword(String password) => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Oturum açık değil.');
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
  });

  @override
  Future<void> deleteAccount({required String password}) => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException('Oturum açık değil.');
    // Firebase hassas işlemlerde yakın zamanda giriş ister.
    await verifyPassword(password);
    // Grup verisi (skor, ilerleme, not) ve üyelikler; ardından profil.
    await FirestoreSocialRepository(_db, _toAppUser(user)).leaveAllGroups();
    await _db.collection('users').doc(user.uid).delete();
    await _store.removePrefix('u.${user.uid}.');
    await user.delete();
    _current = null;
  });

  /// Firebase hata kodlarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
  static String messageFor(String code) => switch (code) {
    'email-already-in-use' => 'Bu e-posta ile zaten bir hesap var.',
    'invalid-email' => 'Geçerli bir e-posta adresi gir.',
    'weak-password' => 'Şifre en az 6 karakter olmalı.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' ||
    'INVALID_LOGIN_CREDENTIALS' => 'E-posta ya da şifre hatalı.',
    'too-many-requests' => 'Çok fazla deneme yapıldı. Biraz sonra tekrar dene.',
    'network-request-failed' => 'İnternet bağlantısı yok gibi görünüyor.',
    'user-disabled' => 'Bu hesap devre dışı bırakılmış.',
    _ => 'Bir sorun oluştu ($code). Tekrar dene.',
  };

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(messageFor(e.code));
    }
  }
}
