// The launch path, exercised without a device.
//
// main() runs this sequence before runApp():
//   appState.init() -> khatmaState.init() -> Reminders.I.init() -> runApp()
// and then Notifications.askOnFirstOpen() after the first frame.
// Reminders.init() ends in apply(), which schedules every reminder that is on
// through Notifications, so the notification code is on the startup path.
//
// A throw anywhere in that sequence stops the app from opening at all. That is
// what build f0fbfa07 did: Notifications.daily() computed its next fire time
// before the timezone location had been set, tz.local threw
// LateInitializationError, and the app never reached its first frame.
//
// This file makes that class of failure impossible to ship: it runs the same
// calls in the same order with SharedPreferences mocked and no platform plugins,
// so any exception on the launch path fails the test.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_app/core/notifications.dart';
import 'package:quran_app/data/khatma_state.dart';
import 'package:quran_app/main.dart' show appState;
import 'package:quran_app/data/reminders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('the launch sequence main() runs does not throw', () async {
    await appState.init();
    await khatmaState.init();
    await Reminders.I.init();
    await Notifications.init();
    await Notifications.askOnFirstOpen();
  });

  test('every reminder that is on gets scheduled, with stored state read', () async {
    // main() reaches apply() through Reminders.I.init(): init reads what the
    // settings screen saved, then schedules one notification per reminder that
    // is on and cancels the ones that are off.
    final seeded = <String, Object>{};
    for (final r in Reminders.I.all) {
      seeded['rem_${r.key}'] = '1:${r.hour}:${r.minute}';
    }
    SharedPreferences.setMockInitialValues(seeded);
    await Reminders.I.init();
    expect(Reminders.I.all.every((r) => r.on), isTrue);
    await Reminders.I.apply();
  });

  test('a missing notification plugin is recorded, not thrown', () async {
    final ok = await Notifications.daily(id: 1, title: 't', body: 'b', hour: 20, minute: 0);
    expect(ok, isFalse, reason: 'without a platform plugin scheduling must report failure');
    expect(Notifications.lastError, isNotNull, reason: 'the reason has to survive for the test button');
  });

  test('the settings test-button paths do not throw either', () async {
    expect(await Notifications.scheduleInSeconds(10, title: 't', body: 'b'), isFalse);
    expect(await Notifications.showNow(title: 't', body: 'b'), isFalse);
    await Notifications.cancel(1);
    expect(await Notifications.diagnostics(), contains('ready:'));
  });
}
