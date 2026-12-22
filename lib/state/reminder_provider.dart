import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../services/reminder_scheduler.dart';

/// Sabah hatırlatıcısı ayarı. Bildirim cihaza ait olduğu için ayar
/// kullanıcıya değil cihaza kaydedilir.
class ReminderProvider extends ChangeNotifier {
  ReminderProvider(this._store, this._scheduler) {
    final saved = _store.readMap(_key);
    if (saved != null) {
      _enabled = saved['enabled'] as bool? ?? false;
      _hour = saved['hour'] as int? ?? 7;
      _minute = saved['minute'] as int? ?? 0;
    }
  }

  static const _key = 'reminder';

  final LocalStore _store;
  final ReminderScheduler _scheduler;

  bool _enabled = false;
  int _hour = 7;
  int _minute = 0;
  String? _error;

  bool get isSupported => _scheduler.isSupported;
  bool get enabled => _enabled;
  int get hour => _hour;
  int get minute => _minute;

  /// Son işlemde kullanıcıya gösterilecek bir sorun olduysa.
  String? get error => _error;

  String get timeLabel =>
      '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';

  /// Hatırlatıcıyı açar/kapatır. İzin verilmezse kapalı kalır.
  Future<void> setEnabled(bool value) async {
    _error = null;
    if (value) {
      if (!await _scheduler.requestPermission()) {
        _error = 'Bildirim izni verilmedi. Telefon ayarlarından açabilirsin.';
        _enabled = false;
        notifyListeners();
        return;
      }
      await _scheduler.scheduleDaily(_hour, _minute);
    } else {
      await _scheduler.cancel();
    }
    _enabled = value;
    await _save();
    notifyListeners();
  }

  Future<void> setTime(int hour, int minute) async {
    _hour = hour;
    _minute = minute;
    if (_enabled) await _scheduler.scheduleDaily(hour, minute);
    await _save();
    notifyListeners();
  }

  Future<void> _save() => _store.writeJson(_key, {
    'enabled': _enabled,
    'hour': _hour,
    'minute': _minute,
  });
}
