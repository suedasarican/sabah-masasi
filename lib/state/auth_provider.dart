import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../models/app_user.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Oturum durumunu yöneten provider. Ekranlar bu sınıfı dinler,
/// giriş/çıkış olduğunda uygulama otomatik olarak doğru ekrana geçer.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository, {this.onAccountDeleted});

  /// Hesap silinince, depoda `u.<id>.` dışında kalan verileri (günlük
  /// fotoğrafları) temizlemek için çağrılır.
  final Future<void> Function(String userId)? onAccountDeleted;

  final AuthRepository _repository;

  AuthStatus _status = AuthStatus.unknown;
  bool _busy = false;
  String? _error;

  AuthStatus get status => _status;
  AppUser? get user => _repository.currentUser;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> restore() async {
    final user = await _repository.restoreSession();
    _status = user == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => _repository.signIn(email: email, password: password));

  Future<bool> register(String name, String email, String password) => _run(
    () => _repository.register(name: name, email: email, password: password),
  );

  Future<void> signOut() async {
    await _repository.signOut();
    _status = AuthStatus.signedOut;
    notifyListeners();
  }

  /// Hesabı siler. Başarısızsa hata mesajını döndürür.
  Future<String?> deleteAccount(String password) async {
    final userId = user?.id;
    try {
      await _repository.deleteAccount(password: password);
    } on AuthException catch (e) {
      return e.message;
    }
    // Hesap silindi; dosya temizliği çıkışı bekletmez.
    if (userId != null) unawaited(onAccountDeleted?.call(userId));
    _status = AuthStatus.signedOut;
    notifyListeners();
    return null;
  }

  /// Şifre doğruysa null, değilse hata mesajı döndürür.
  Future<String?> verifyPassword(String password) async {
    try {
      await _repository.verifyPassword(password);
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<AppUser> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      _status = AuthStatus.signedIn;
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Beklenmeyen bir hata oluştu. Lütfen tekrar dene.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
