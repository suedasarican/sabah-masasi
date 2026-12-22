import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../data/user_data_repository.dart';

/// Günlüğün 4 haneli PIN kilidi. PIN düz metin saklanmaz (tuz + SHA-256).
///
/// Bu bir ekran kilididir: telefonu eline alan birinin günlüğü okumasını
/// önler, cihazdaki veriyi şifrelemez.
class JournalLockProvider extends ChangeNotifier {
  JournalLockProvider(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final UserDataRepository _repository;
  final DateTime Function() _clock;

  static const pinLength = 4;
  static const maxAttempts = 5;
  static const cooldown = Duration(seconds: 30);

  Map<String, dynamic>? _config;
  bool _loaded = false;
  bool _locked = true;
  int _suspended = 0;

  bool get enabled => _config != null;

  /// Kilit bilgisi okunana kadar günlük gösterilmez.
  bool get locked => !_loaded || (enabled && _locked);
  bool get loaded => _loaded;

  /// Çok fazla yanlış denemeden sonra beklenecek süre.
  Duration get waitTime {
    final until = DateTime.tryParse(_config?['until'] as String? ?? '');
    if (until == null) return Duration.zero;
    final left = until.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> load() async {
    _config = await _repository.loadJournalLock();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    final random = Random.secure();
    final salt = base64Url.encode(
      List.generate(16, (_) => random.nextInt(256)),
    );
    _locked = false;
    await _save({'salt': salt, 'hash': _hash(pin, salt)});
  }

  Future<void> disable() => _save(null);

  Future<bool> unlock(String pin) async {
    final config = _config;
    if (config == null) return true;
    if (waitTime > Duration.zero) return false;
    if (_hash(pin, config['salt'] as String) == config['hash']) {
      _locked = false;
      await _save({'salt': config['salt'], 'hash': config['hash']});
      return true;
    }
    final fails = (config['fails'] as int? ?? 0) + 1;
    await _save({
      'salt': config['salt'],
      'hash': config['hash'],
      if (fails < maxAttempts) 'fails': fails,
      if (fails >= maxAttempts)
        'until': _clock().add(cooldown).toIso8601String(),
    });
    return false;
  }

  /// Uygulama arka plana geçince günlük yeniden kilitlenir.
  void lock() {
    if (!enabled || _locked || _suspended > 0) return;
    _locked = true;
    notifyListeners();
  }

  /// Fotoğraf ya da dosya seçerken uygulama arka plana geçer; bu sırada
  /// günlük kilitlenmez.
  Future<T> whileUnlocked<T>(Future<T> Function() action) async {
    _suspended++;
    try {
      return await action();
    } finally {
      _suspended--;
    }
  }

  Future<void> _save(Map<String, dynamic>? config) async {
    _config = config;
    notifyListeners();
    await _repository.saveJournalLock(config);
  }

  static String _hash(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();
}
