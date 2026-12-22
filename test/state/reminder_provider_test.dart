import 'package:flutter_test/flutter_test.dart';
import 'package:sabah_masasi/data/local_store.dart';
import 'package:sabah_masasi/services/reminder_scheduler.dart';
import 'package:sabah_masasi/state/reminder_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.grant = true});

  final bool grant;
  final calls = <String>[];

  @override
  bool get isSupported => true;

  @override
  Future<bool> requestPermission() async {
    calls.add('permission');
    return grant;
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async =>
      calls.add('schedule $hour:$minute');

  @override
  Future<void> cancel() async => calls.add('cancel');
}

void main() {
  late LocalStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
  });

  test(
    'açınca izin ister ve kurar; saat değişince yeniden kurar; kapatınca iptal',
    () async {
      final fake = FakeScheduler();
      final p = ReminderProvider(store, fake);
      expect(p.enabled, isFalse);
      expect(p.timeLabel, '07:00');

      await p.setEnabled(true);
      await p.setTime(6, 45);
      await p.setEnabled(false);
      expect(fake.calls, [
        'permission',
        'schedule 7:0',
        'schedule 6:45',
        'cancel',
      ]);

      // Ayar kalıcı.
      final again = ReminderProvider(store, FakeScheduler());
      expect(again.enabled, isFalse);
      expect(again.timeLabel, '06:45');
    },
  );

  test('kapalıyken saat değişirse bildirim kurulmaz', () async {
    final fake = FakeScheduler();
    await ReminderProvider(store, fake).setTime(8, 5);
    expect(fake.calls, isEmpty);
  });

  test('izin verilmezse kapalı kalır ve hata gösterir', () async {
    final fake = FakeScheduler(grant: false);
    final p = ReminderProvider(store, fake);
    await p.setEnabled(true);
    expect(p.enabled, isFalse);
    expect(p.error, contains('izni'));
    expect(fake.calls, ['permission']);
  });

  test('web için boş zamanlayıcı desteklenmiyor', () async {
    const noop = NoopReminderScheduler();
    expect(noop.isSupported, isFalse);
    expect(await noop.requestPermission(), isFalse);
  });

  test('sonraki hatırlatma anı: saat geçtiyse yarın', () {
    tz_data.initializeTimeZones();
    final ist = tz.getLocation('Europe/Istanbul');
    final now = tz.TZDateTime(ist, 2026, 12, 22, 8, 30);
    expect(nextInstanceOf(9, 0, now), tz.TZDateTime(ist, 2026, 12, 22, 9));
    expect(nextInstanceOf(7, 0, now), tz.TZDateTime(ist, 2026, 12, 23, 7));
    expect(nextInstanceOf(8, 30, now), tz.TZDateTime(ist, 2026, 12, 23, 8, 30));
  });
}
