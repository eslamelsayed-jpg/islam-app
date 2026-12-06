import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Daily local notifications: the wird reminder and one per adhkar category.
/// Everything is a repeating wall-clock time (DateTimeComponents.time), so the
/// system re-fires it every day without the app running.
class Notifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _channelId = 'reminders';
  static const _channelName = 'التذكيرات';
  static const _channelDesc = 'تذكير الورد وأذكار اليوم';

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    _useDeviceZone();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    try {
      await _plugin.initialize(settings);
      _ready = true;
    } catch (e) {
      debugPrint('notifications init failed: $e');
    }
  }

  /// The timezone database has no "device zone" name on Android without an extra
  /// plugin, so pick the location whose current UTC offset matches the device's.
  /// Egypt has DST, so a zone with the same rules is picked rather than a fixed one.
  static void _useDeviceZone() {
    final offset = DateTime.now().timeZoneOffset;
    for (final name in tz.timeZoneDatabase.locations.keys) {
      try {
        final loc = tz.getLocation(name);
        if (tz.TZDateTime.now(loc).timeZoneOffset == offset) {
          tz.setLocalLocation(loc);
          return;
        }
      } catch (_) {}
    }
  }

  static Future<bool> requestPermissions() async {
    final a = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    var ok = true;
    try {
      ok = await a?.requestNotificationsPermission() ?? true;
      await a?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('notification permission: $e');
    }
    return ok;
  }

  static tz.TZDateTime _next(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }

  static Future<void> daily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        _next(hour, minute),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('schedule $id failed: $e');
    }
  }

  static Future<void> cancel(int id) async {
    await init();
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('cancel $id failed: $e');
    }
  }
}
