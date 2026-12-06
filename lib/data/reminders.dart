import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/notifications.dart';
import 'azkar_data.dart';

/// One reminder: whether it fires, and at what wall-clock time.
class Reminder {
  final String key;
  final String title;
  final String body;
  final int id;
  bool on;
  int hour;
  int minute;
  Reminder(this.key, this.title, this.body, this.id,
      {required this.on, required this.hour, required this.minute});
}

/// The wird reminder plus one reminder for each adhkar category that raises a
/// notification: الصباح، المساء، النوم، الاستيقاظ. بعد الصلاة وفي الصلاة stay in
/// the app with no notification. Times are the user's own, not prayer times.
class Reminders extends ChangeNotifier {
  static final Reminders I = Reminders._();
  Reminders._();

  static const wirdKey = 'wird';
  final List<Reminder> all = [
    Reminder(wirdKey, 'وردك اليومي', 'حان وقت وردك من القرآن', 1, on: true, hour: 20, minute: 0),
    Reminder('azkar_${AzkarCategory.morning.name}', 'أذكار الصباح', 'حان وقت أذكار الصباح',
        10 + AzkarCategory.morning.index, on: true, hour: 6, minute: 0),
    Reminder('azkar_${AzkarCategory.evening.name}', 'أذكار المساء', 'حان وقت أذكار المساء',
        10 + AzkarCategory.evening.index, on: true, hour: 17, minute: 0),
    Reminder('azkar_${AzkarCategory.sleep.name}', 'أذكار النوم', 'حان وقت أذكار النوم',
        10 + AzkarCategory.sleep.index, on: true, hour: 22, minute: 30),
    Reminder('azkar_${AzkarCategory.wakeUp.name}', 'أذكار الاستيقاظ', 'حان وقت أذكار الاستيقاظ',
        10 + AzkarCategory.wakeUp.index, on: false, hour: 5, minute: 0),
  ];

  Reminder byKey(String k) => all.firstWhere((r) => r.key == k);

  SharedPreferences? _p;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    for (final r in all) {
      final s = _p!.getString('rem_${r.key}');
      if (s == null) continue;
      final parts = s.split(':');
      if (parts.length != 3) continue;
      r.on = parts[0] == '1';
      r.hour = int.tryParse(parts[1]) ?? r.hour;
      r.minute = int.tryParse(parts[2]) ?? r.minute;
    }
    await apply();
  }

  bool get anyOn => all.any((r) => r.on);

  Future<void> _save(Reminder r) async {
    await _p?.setString('rem_${r.key}', '${r.on ? 1 : 0}:${r.hour}:${r.minute}');
  }

  /// Pushes the stored state to the system: on -> (re)schedule, off -> cancel.
  /// Cancelling by id also removes anything a previous build left behind, so a
  /// reminder that is switched off never fires.
  Future<void> apply() async {
    for (final r in all) {
      if (r.on) {
        await Notifications.daily(
            id: r.id, title: r.title, body: r.body, hour: r.hour, minute: r.minute);
      } else {
        await Notifications.cancel(r.id);
      }
    }
  }

  Future<void> setOn(Reminder r, bool v) async {
    r.on = v;
    notifyListeners();
    if (v) await Notifications.requestPermissions();
    await _save(r);
    if (v) {
      await Notifications.daily(
          id: r.id, title: r.title, body: r.body, hour: r.hour, minute: r.minute);
    } else {
      await Notifications.cancel(r.id);
    }
  }

  Future<void> setTime(Reminder r, int hour, int minute) async {
    r.hour = hour;
    r.minute = minute;
    notifyListeners();
    await _save(r);
    if (r.on) {
      await Notifications.daily(
          id: r.id, title: r.title, body: r.body, hour: r.hour, minute: r.minute);
    }
  }
}
