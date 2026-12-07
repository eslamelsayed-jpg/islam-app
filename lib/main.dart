import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'core/config.dart';
import 'core/notifications.dart';
import 'data/app_state.dart';
import 'data/audio_store.dart';
import 'data/khatma_state.dart';
import 'data/listen_player.dart';
import 'data/listen_service.dart';
import 'data/quran_repository.dart';
import 'data/reminders.dart';
import 'screens/splash_screen.dart';

final appState = AppState();

/// The background service for the listening section. Null when the platform
/// refused to start it; the listening screens then simply cannot play.
ListenAudioHandler? listenAudio;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.init();
  await khatmaState.init(); // after appState: migrates the old khatma progress once
  await Reminders.I.init(); // re-applies the saved daily reminders to the system
  try {
    await AudioStore.I.init();
  } catch (_) {}
  try {
    final h = await AudioService.init(
      builder: () => ListenAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'app.islam.quran_app.listen',
        androidNotificationChannelName: 'الاستماع فقط',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
    listenAudio = h;
    ListenPlayer.I.attach(h);
  } catch (_) {
    listenAudio = null;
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
