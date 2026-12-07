import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'core/config.dart';
import 'core/notifications.dart';
import 'data/app_state.dart';
import 'data/audio_store.dart';
import 'data/khatma_state.dart';
import 'data/listen_data.dart';
import 'data/listen_player.dart';
import 'data/listen_service.dart';
import 'data/quran_repository.dart';
import 'data/reminders.dart';
import 'screens/splash_screen.dart';

final appState = AppState();

/// The background service for the listening section. Null when the platform
/// refused to start it; the listening screens then simply cannot play.
ListenAudioHandler? listenAudio;

/// Why [listenAudio] is null, in the system's own words. Shown in the listening
/// tab, so a refused service can never look like a dead play button with no
/// explanation.
String? listenInitError;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.init();
  await khatmaState.init(); // after appState: migrates the old khatma progress once
  await Reminders.I.init(); // re-applies the saved daily reminders to the system
  try {
    await AudioStore.I.init();
  } catch (_) {}
  // The listen channel has to exist before AudioService.init(): the service
  // would otherwise create its own at IMPORTANCE_LOW and it could never be
  // raised. init() is idempotent, so calling it here is free.
  await Notifications.init();
  // A card left behind by a previous session (the process was killed while a
  // recording played, or the app was swiped away and the cancel never landed)
  // is cleared here, before anything can post a new one. Both cards: audio_service
  // does not cancel its own notification unless its platform stop runs.
  Notifications.cancelListenCards();
  try {
    final h = await AudioService.init(
      builder: () => ListenAudioHandler(),
      config: const AudioServiceConfig(
        // The channel Notifications.init() already created at high importance;
        // audio_service uses it as it is instead of making its own silent one.
        androidNotificationChannelId: Notifications.listenChannelId,
        androidNotificationChannelName: Notifications.listenChannelName,
        // The same monochrome glyph as our own status card: the launcher mipmap
        // is an adaptive icon and is not a valid notification small icon.
        androidNotificationIcon: 'drawable/ic_stat_listen',
        // Ongoing: the media card stays put while it plays and cannot be swiped
        // away by accident.
        androidNotificationOngoing: true,
        // A tap on the card opens the app again instead of doing nothing.
        androidNotificationClickStartsActivity: true,
        androidStopForegroundOnPause: true,
      ),
    );
    listenAudio = h;
    listenInitError = null;
    ListenPlayer.I.attach(h);
    _wireListenStatus(h);
    // The status card's «إيقاف» button arrives as a notification action; only
    // this handler can actually stop playback.
    Notifications.setListenStopHandler(() => h.stop());
  } catch (e) {
    // Swallowing this left a play button that did nothing and said nothing.
    // It is recorded now and shown in the listening tab.
    listenAudio = null;
    listenInitError = '$e';
    debugPrint('listen service refused: $e');
  }
  runApp(const QuranApp());
  // Notification permission, asked on first open once the splash is on screen.
  WidgetsBinding.instance.addPostFrameCallback((_) => Notifications.askOnFirstOpen());
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          ThemeData theme(Brightness b) => ThemeData(
                useMaterial3: true,
                fontFamily: 'Tajawal',
                fontFamilyFallback: const ['Amiri', 'AmiriQuran'],
                colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: b),
                scaffoldBackgroundColor:
                    b == Brightness.dark ? const Color(0xFF101412) : const Color(0xFFFAF7F0),
              );
          return MaterialApp(
            title: AppConfig.nameEn,
            debugShowCheckedModeBanner: false,
            theme: theme(Brightness.light),
            darkTheme: theme(Brightness.dark),
            themeMode: appState.dark ? ThemeMode.dark : ThemeMode.light,
            home: const SplashScreen(),
          );
        },
      );
}

Future<void> bootstrap() => QuranRepository.load();

/// Keeps the ongoing «جاري الاستماع» card in step with the player.
///
/// Posted when playback starts, re-posted with the new text when the track
/// changes, and cancelled only when playback stops (the player goes idle, which
/// is what stop() and the app being closed both produce). Pausing leaves it
/// alone on purpose: the requirement is a card that is there the whole time the
/// app is running, and only goes when the app is closed.
void _wireListenStatus(ListenAudioHandler h) {
  String? lastText;
  h.player.playerStateStream.listen((s) async {
    final active = s.playing &&
        s.processingState != ProcessingState.idle &&
        s.processingState != ProcessingState.completed;
    if (active) {
      final t = h.track;
      if (t == null) return;
      final sheikh = ListenLibrary.byId(h.collectionId ?? '')?.sheikh ?? '';
      final text = sheikh.isEmpty ? t.title : '$sheikh · ${t.title}';
      if (text == lastText) return;
      lastText = text;
      await Notifications.showListenStatus(text: text);
      return;
    }
    if (s.processingState == ProcessingState.idle && lastText != null) {
      lastText = null;
      await Notifications.cancelListenStatus();
    }
  });
}
