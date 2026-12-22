import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Günlük sabah hatırlatıcısını işletim sistemine kurar. Arayüz soyut tutulur;
/// testlerde ve web'de sahte/boş uygulama kullanılır.
abstract class ReminderScheduler {
  /// Bu platformda bildirim kurulabiliyor mu? (Web'de hayır.)
  bool get isSupported;

  /// Kullanıcıdan bildirim izni ister. İzin verildiyse true.
  Future<bool> requestPermission();

  /// Her gün [hour]:[minute]'te tekrarlanan bildirimi kurar (öncekini değiştirir).
  Future<void> scheduleDaily(int hour, int minute);

  Future<void> cancel();
}

/// Bildirim kurulamayan platformlar (web) için.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  bool get isSupported => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> scheduleDaily(int hour, int minute) async {}

  @override
  Future<void> cancel() async {}
}

/// Android ve iOS için flutter_local_notifications ile gerçek uygulama.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Platforma uygun zamanlayıcıyı döndürür.
  static ReminderScheduler forPlatform() =>
      kIsWeb ? const NoopReminderScheduler() : LocalReminderScheduler();

  static const _id = 7;
  static const _channel = AndroidNotificationDetails(
    'sabah_hatirlatici',
    'Sabah hatırlatıcısı',
    channelDescription: 'Her sabah, sabah masasını kurma zamanını hatırlatır.',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  @override
  bool get isSupported => true;

  Future<void> _init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    await _init();
    await _plugin.cancel(id: _id);
    await _plugin.zonedSchedule(
      id: _id,
      title: 'Sabah masan hazır ☕',
      body: 'Telefonu bir kenara bırakmadan önce bugünün menüsüne bak.',
      scheduledDate: nextInstanceOf(hour, minute, tz.TZDateTime.now(tz.local)),
      notificationDetails: const NotificationDetails(
        android: _channel,
        iOS: DarwinNotificationDetails(),
      ),
      // Kesin alarm izni istememek için esnek zamanlama: birkaç dakika
      // kayabilir, sabah hatırlatıcısı için yeterli.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: _id);
  }
}

/// [now]'dan sonraki ilk [hour]:[minute] anı.
tz.TZDateTime nextInstanceOf(int hour, int minute, tz.TZDateTime now) {
  var at = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
  return at;
}
