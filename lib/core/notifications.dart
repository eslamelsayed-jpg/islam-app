import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Daily local notifications: the wird reminder and one per adhkar category.
/// Everything is a repeating wall-clock time (DateTimeComponents.time), so the
/// system re-fires it every day without the app running.
class Notifications {
  // Every public method here swallows its own failures and records them in
  // [lastError]. This class is on the startup path (main() schedules the saved
  // reminders before runApp), so a throw from it must never stop the app opening.
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// The last failure, in the system's own words. Shown by the settings test
  /// button, so a silent "nothing happened" can never happen again: every call
  /// below records why it failed instead of only printing to the console.
  static String? lastError;

  // A new id on purpose: a channel's importance can never be raised after it has
  // been created, and the first one ('reminders') was created at default
  // importance, so reminders landed silently in the shade. This one is created
  // high, which is what makes the reminder pop up on screen.
  static const _channelId = 'reminders_high';
  static const _channelName = 'التذكيرات';
  static const _channelDesc = 'تذكير الورد وأذكار اليوم';

  /// The listen service's own channel.
  ///
  /// audio_service creates its channel with IMPORTANCE_LOW, and a channel's
  /// importance can never be raised once it exists. So the app creates this
  /// channel here, at high importance, before AudioService.init() runs: the
  /// service then finds the channel already there and posts its media
  /// notification into it, which is what makes it surface instead of sitting
  /// quietly in the shade.
  // A third, brand-new id on purpose. Android never changes a channel's
  // importance once the channel exists on the device, and the two earlier ids
  // were created by audio_service itself at IMPORTANCE_LOW on his phone, so
  // reusing either of them would keep the silent behaviour no matter what this
  // app asks for. This id has never existed anywhere.
  static const listenChannelId = 'app.islam.quran_app.nowplaying_v3';
  static const listenChannelName = 'الاستماع فقط';
  static const listenChannelDesc = 'مشغّل التلاوات وأزراره من خارج التطبيق';

  /// Our own ongoing card for the listening section, separate from the media
  /// card audio_service posts. Android shows a media card in the media area of
  /// the shade and often suppresses its heads-up, so visibility is carried by
  /// this one instead: it is posted when playback starts, updated when the track
  /// changes, and cancelled only when playback stops or the app is closed.
  static const listenStatusChannelId = 'app.islam.quran_app.listen_status';
  static const listenStatusChannelName = 'الاستماع';
  static const listenStatusChannelDesc = 'بطاقة التشغيل التي تبقى ما دام التطبيق يعمل';

  /// Fixed id, so posting again updates the same card instead of stacking them.
  static const _listenStatusId = 9500;

  /// Set once the first-open permission prompt has been answered.
  static const _askedKey = 'notif_permission_asked';

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static bool get ready => _ready;

  static Future<void> init() async {
    if (_ready) return;
    // Nothing in this method may throw. main() awaits Reminders.init() before
    // runApp(), and that schedules through this class, so an exception here
    // stopped the app from opening at all.
    try {
      tzdata.initializeTimeZones();
    } catch (e) {
      lastError = 'tz data: $e';
      debugPrint('notifications tz data failed: $e');
    }
    try {
      // tz.local throws until a location is set, and every time helper below
      // reads it, so a usable default goes in before the device zone is matched.
      tz.setLocalLocation(tz.UTC);
      _useDeviceZone();
    } catch (e) {
      lastError = 'tz local: $e';
      debugPrint('notifications tz local failed: $e');
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _onResponse,
      );
    } catch (e) {
      lastError = 'initialize: $e';
      debugPrint('notifications init failed: $e');
      return;
    }
    // The channel has to exist before anything posts. A failure here must not
    // disable scheduling, so it is recorded and the rest carries on.
    try {
      await _android?.createNotificationChannel(const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.max,
      ));
    } catch (e) {
      lastError = 'channel: $e';
      debugPrint('notification channel failed: $e');
    }
    // The status card's channel, created at the same high importance.
    try {
      await _android?.createNotificationChannel(const AndroidNotificationChannel(
        listenStatusChannelId,
        listenStatusChannelName,
        description: listenStatusChannelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ));
    } catch (e) {
      lastError = 'listen status channel: $e';
      debugPrint('listen status channel failed: $e');
    }
    // The listen channel has to exist before AudioService.init() (main.dart),
    // because audio_service would otherwise create it at IMPORTANCE_LOW and it
    // could never be raised afterwards.
    try {
      await _android?.createNotificationChannel(const AndroidNotificationChannel(
        listenChannelId,
        listenChannelName,
        description: listenChannelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      ));
    } catch (e) {
      lastError = 'listen channel: $e';
      debugPrint('listen notification channel failed: $e');
    }
    _ready = true;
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

  /// The Android 13+ runtime notification permission. Returns the answer, or
  /// null when the call itself failed (recorded in [lastError]).
  static Future<bool?> ensureNotificationPermission() async {
    try {
      await init();
      final granted = await _android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      lastError = 'requestNotificationsPermission: $e';
      debugPrint('notification permission: $e');
      return null;
    }
  }

  /// Whether the system currently allows this app's notifications, as Android
  /// reports it. This is the truth about the permission; the value that comes
  /// back from requestNotificationsPermission() only says what the dialog did,
  /// and reading it as the permission is what printed «ممنوع» on a phone that
  /// was receiving notifications.
  static Future<bool?> notificationsAllowed() async {
    try {
      await init();
      return await _android?.areNotificationsEnabled();
    } catch (e) {
      lastError = 'areNotificationsEnabled: $e';
      debugPrint('areNotificationsEnabled failed: $e');
      return null;
    }
  }

  /// Asks once, on first open, while the user is looking at the app. The "asked"
  /// flag is written only after the system actually answered, so a failed call
  /// asks again on the next open instead of being swallowed forever.
  static Future<void> askOnFirstOpen() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_askedKey) ?? false) return;
      await init();
      if (!_ready) return; // retry next open, the flag stays unset
      // Already allowed (older Android, or granted before this install): no prompt.
      if (await _android?.areNotificationsEnabled() == true) {
        await p.setBool(_askedKey, true);
        return;
      }
      final granted = await ensureNotificationPermission();
      if (granted != null) await p.setBool(_askedKey, true);
    } catch (e) {
      lastError = 'first-open: $e';
      debugPrint('first-open permission: $e');
    }
  }

  /// Called when the user turns a reminder on: notification permission, plus the
  /// exact-alarm permission Android 12+ needs to fire at the chosen minute.
  static Future<bool> requestPermissions() async {
    final ok = await ensureNotificationPermission() ?? false;
    try {
      final a = _android;
      if (a != null && !(await a.canScheduleExactNotifications() ?? true)) {
        await a.requestExactAlarmsPermission();
      }
    } catch (e) {
      lastError = 'exact alarm permission: $e';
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

  /// "Now" in the local zone, or in UTC if the zone is not set yet. Never throws.
  static tz.TZDateTime _nowLocal() {
    try {
      return tz.TZDateTime.now(tz.local);
    } catch (e) {
      debugPrint('notifications local zone not ready, using UTC: $e');
      return tz.TZDateTime.from(DateTime.now(), tz.UTC);
    }
  }

  /// The next time of day at [hour]:[minute], local. Never throws: if the zone
  /// is not up yet it falls back to the device clock in UTC, which still gives
  /// the system a valid instant.
  static tz.TZDateTime _next(int hour, int minute) {
    try {
      final now = tz.TZDateTime.now(tz.local);
      var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      return at;
    } catch (e) {
      lastError = 'next time: $e';
      debugPrint('notifications _next fell back to UTC: $e');
      final now = DateTime.now();
      var at = DateTime(now.year, now.month, now.day, hour, minute);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      return tz.TZDateTime.from(at, tz.UTC);
    }
  }

  /// High importance, high priority: sound, vibration and a heads-up popup, not
  /// a quiet line in the shade. Every reminder and the test button post through
  /// this one object, so there is no path left on the old silent channel.
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    ),
  );

  /// The status card's own details: high importance, an explicit monochrome
  /// small icon, ongoing, and onlyAlertOnce so a track change updates the text
  /// without buzzing again.
  static const _statusDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      listenStatusChannelId,
      listenStatusChannelName,
      channelDescription: listenStatusChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      icon: 'ic_stat_listen',
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      showWhen: false,
      playSound: false,
      enableVibration: false,
      category: AndroidNotificationCategory.service,
      visibility: NotificationVisibility.public,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          listenStopActionId,
          'إيقاف',
          icon: DrawableResourceAndroidBitmap('ic_listen_stop'),
          showsUserInterface: true,
        ),
      ],
    ),
  );

  /// The one place that talks to zonedSchedule. Reminders and the settings test
  /// button both come through here, so the test proves the real path.
  static Future<bool> _scheduleAt(
    int id,
    String title,
    String body,
    tz.TZDateTime when, {
    bool repeatDaily = false,
  }) async {
    // This runs at startup through Reminders.apply(), so nothing may escape it.
    try {
      await init();
      if (!_ready) {
        lastError ??= 'plugin not initialized';
        return false;
      }
      var mode = await _scheduleMode();
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          await _plugin.zonedSchedule(
            id,
            title,
            body,
            when,
            _details,
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
          );
          lastError = null;
          return true;
        } catch (e) {
          lastError = 'zonedSchedule($mode): $e';
          debugPrint('schedule $id failed ($mode): $e');
          // The system refused the exact alarm: schedule it inexactly instead of
          // leaving the reminder with nothing behind it.
          if (mode != AndroidScheduleMode.exactAllowWhileIdle) return false;
          mode = AndroidScheduleMode.inexactAllowWhileIdle;
        }
      }
      return false;
    } catch (e) {
      lastError = 'schedule: $e';
      debugPrint('schedule $id threw: $e');
      return false;
    }
  }

  static Future<bool> daily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    // The time is computed AFTER init(): the zone is not set before it, and
    // reading tz.local first is what crashed the app on launch.
    await init();
    if (!_ready) {
      lastError ??= 'plugin not initialized';
      return false;
    }
    return _scheduleAt(id, title, body, _next(hour, minute), repeatDaily: true);
  }

  /// One notification [seconds] from now, through the same path as a reminder.
  static Future<bool> scheduleInSeconds(
    int seconds, {
    required String title,
    required String body,
    int id = 9001,
  }) async {
    await init();
    if (!_ready) {
      lastError ??= 'plugin not initialized';
      return false;
    }
    return _scheduleAt(id, title, body, _nowLocal().add(Duration(seconds: seconds)));
  }

  /// Posts a notification right now (the settings test button).
  static Future<bool> showNow({
    required String title,
    required String body,
    int id = 9000,
  }) async {
    try {
      await init();
      if (!_ready) {
        lastError ??= 'plugin not initialized';
        return false;
      }
      await _plugin.show(id, title, body, _details);
      lastError = null;
      return true;
    } catch (e) {
      lastError = 'show: $e';
      debugPrint('show failed: $e');
      return false;
    }
  }

  /// A plain-text report of everything the system will tell us, for the settings
  /// test button.
  static Future<String> diagnostics() async {
    final b = StringBuffer();
    b.writeln('ready: $_ready');
    try {
      b.writeln('tz: ${tz.local.name} ${tz.TZDateTime.now(tz.local).timeZoneOffset}');
    } catch (e) {
      b.writeln('tz: error $e');
    }
    try {
      b.writeln('allowed: ${await _android?.areNotificationsEnabled()}');
    } catch (e) {
      b.writeln('allowed: error $e');
    }
    try {
      b.writeln('exact alarms: ${await _android?.canScheduleExactNotifications()}');
    } catch (e) {
      b.writeln('exact alarms: error $e');
    }
    try {
      final pending = await _plugin.pendingNotificationRequests();
      b.writeln('pending: ${pending.length} ${pending.map((p) => p.id).toList()}');
    } catch (e) {
      b.writeln('pending: error $e');
    }
    if (lastError != null) b.writeln('last error: $lastError');
    return b.toString();
  }

  /// The ongoing «جاري الاستماع» card. Ongoing and not auto-cancelled, so it
  /// cannot be swiped away and it stays through pausing and through the app
  /// going to the background. Tapping it opens the app.
  static Future<bool> showListenStatus({required String text}) async {
    try {
      await init();
      if (!_ready) {
        lastError ??= 'plugin not initialized';
        return false;
      }
      await _plugin.show(_listenStatusId, 'جاري الاستماع', text, _statusDetails);
      lastStatusError = null;
      return true;
    } catch (e) {
      lastError = 'listen status: $e';
      lastStatusError = '$e';
      debugPrint('listen status failed: $e');
      return false;
    }
  }

  /// The id the status card's «إيقاف» button reports back.
  static const listenStopActionId = 'listen_stop';

  /// Set once the audio handler exists: the card's stop button has to stop
  /// playback, and playback lives in that handler, not in this class.
  static Future<void> Function()? _onListenStop;

  /// True when the button was pressed before the handler was wired (the app was
  /// cold-started straight from the card), so the request is not dropped.
  static bool _stopPending = false;

  static void setListenStopHandler(Future<void> Function() stop) {
    _onListenStop = stop;
    if (_stopPending) {
      _stopPending = false;
      stop().ignore();
    }
  }

  /// Every notification tap and action press comes through here. The card's own
  /// «إيقاف» is the only action that does anything: it opens the app (so the
  /// stop runs where the player lives) and asks for a stop.
  static void _onResponse(NotificationResponse response) {
    if (response.actionId != listenStopActionId) return;
    final stop = _onListenStop;
    if (stop == null) {
      _stopPending = true;
      return;
    }
    stop().ignore();
  }

  /// The last status-card failure in the system's own words, cleared on the next
  /// success. The settings tile prints it verbatim, so a card that does not
  /// appear can never be a silent no-op.
  static String? lastStatusError;

  /// What Android itself reports for the status channel: whether it exists, and
  /// at which importance. A card that is posted but never shown usually means the
  /// channel on the device is not the one we asked for, and this is the only way
  /// to see that from inside the app.
  static Future<String> statusChannelReport() async {
    try {
      await init();
      final chans = await _android?.getNotificationChannels();
      if (chans == null) return 'getNotificationChannels: null';
      final mine = chans.where((c) => c.id == listenStatusChannelId).toList();
      if (mine.isEmpty) {
        final seen = chans.map((c) => '${c.id}:${c.importance.name}').join(', ');
        return 'غير موجودة (الموجود: ${seen.isEmpty ? 'لا شيء' : seen})';
      }
      return 'موجودة، importance=${mine.first.importance.name}';
    } catch (e) {
      lastStatusError = 'channels: $e';
      debugPrint('channel report failed: $e');
      return 'خطأ: $e';
    }
  }

  /// The id audio_service gives its own media notification: AudioService.java
  /// line 62, NOTIFICATION_ID = 1124. It cancels that notification only when the
  /// platform stop actually runs (AudioService.stop -> deactivateMediaSession ->
  /// cancel), and AudioService.onDestroy's own cancel is commented out in
  /// 0.18.19. A process that dies before the platform stop leaves the card
  /// behind, so the app cancels it by id as well.
  static const mediaNotificationId = 1124;

  /// Cancels both listening cards with nothing in front of them: no init(), no
  /// await before the channel calls. The messages are posted before this method
  /// returns, which is what matters on the swipe-out path, where the process can
  /// be gone a moment later.
  static void cancelListenCards() {
    for (final id in const <int>[_listenStatusId, mediaNotificationId]) {
      try {
        _plugin.cancel(id).catchError((Object e) {
          debugPrint('cancel $id failed: $e');
        });
      } catch (e) {
        debugPrint('cancel $id failed: $e');
      }
    }
  }

  /// Removes the status card: playback stopped, or the app is closing.
  static Future<void> cancelListenStatus() async {
    try {
      await init();
      await _plugin.cancel(_listenStatusId);
    } catch (e) {
      lastError = 'listen status cancel: $e';
      debugPrint('listen status cancel failed: $e');
    }
  }

  static Future<void> cancel(int id) async {
    try {
      await init();
      await _plugin.cancel(id);
    } catch (e) {
      lastError = 'cancel: $e';
      debugPrint('cancel $id failed: $e');
    }
  }
}
