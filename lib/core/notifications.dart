import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  /// Set once the first-open permission prompt has been shown.
  static const _askedKey = 'notif_permission_asked';

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    _useDeviceZone();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    try {
      await _plugin.initialize(settings);
      // The channel has to exist before anything posts: a scheduled alarm that
      // wakes with an unknown channel is dropped by the system. Creating it here
      // (init runs at startup, before any reminder is scheduled) means it is
      // always there first. Android ignores the call if it already exists.
      await _android?.createNotificationChannel(const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.defaultImportance,
      ));
      _ready = true;
    } catch (e) {
      debugPrint('notifications init failed: $e');
    }
  }

  /// The timezone database has no "device zone" name on Android without an extra
  /// plugin, so pick the location that matches the device's current UTC offset
  /// and name. Matching the name as well as the offset keeps Egypt on
  /// Africa/Cairo instead of some other zone that happens to share the offset
  /// today but changes to DST on a different date.
  static void _useDeviceZone() {
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    final name = now.timeZoneName;
    String? offsetOnly;
    for (final key in tz.timeZoneDatabase.locations.keys) {
      try {
        final loc = tz.getLocation(key);
        final there = tz.TZDateTime.now(loc);
        if (there.timeZoneOffset != offset) continue;
        if (there.timeZoneName == name) {
          tz.setLocalLocation(loc);
          return;
        }
        offsetOnly ??= key;
      } catch (_) {}
    }
    if (offsetOnly != null) tz.setLocalLocation(tz.getLocation(offsetOnly));
  }

  /// The Android 13+ runtime notification permission. Shows the system dialog
  /// while it is undecided and returns the answer; on older Android there is no
  /// dialog and it reports true.
  static Future<bool> ensureNotificationPermission() async {
    await init();
    try {
      final granted = await _android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('notification permission: $e');
      return true;
    }
  }

  /// Asks once, on first open, while the user is looking at the app. Later
  /// opens do nothing, so a refusal is never nagged about.
  static Future<void> askOnFirstOpen() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_askedKey) ?? false) return;
      await p.setBool(_askedKey, true);
      await ensureNotificationPermission();
    } catch (e) {
      debugPrint('first-open permission: $e');
    }
  }

  /// Called when the user turns a reminder on: notification permission, plus the
  /// exact-alarm permission Android 12+ needs to fire at the chosen minute.
  static Future<bool> requestPermissions() async {
    final ok = await ensureNotificationPermission();
    try {
      final a = _android;
      if (a != null && !(await a.canScheduleExactNotifications() ?? true)) {
        await a.requestExactAlarmsPermission();
      }
    } catch (e) {
      debugPrint('exact alarm permission: $e');
    }
    return ok;
  }

  /// Exact alarms when the system allows them; otherwise the closest inexact
  /// mode, so a reminder still fires (within a few minutes) instead of silently
  /// never being scheduled.
  static Future<AndroidScheduleMode> _scheduleMode() async {
    try {
      final can = await _android?.canScheduleExactNotifications();
      return (can ?? true)
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
  }

  static tz.TZDateTime _next(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  static Future<void> daily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await init();
    if (!_ready) return;
    var mode = await _scheduleMode();
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          _next(hour, minute),
          _details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        return;
      } catch (e) {
        debugPrint('schedule $id failed ($mode): $e');
        // The system refused the exact alarm: schedule it inexactly instead of
        // leaving the reminder with nothing behind it.
        if (mode != AndroidScheduleMode.exactAllowWhileIdle) return;
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
      }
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
