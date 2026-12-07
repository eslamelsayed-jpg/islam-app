import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'core/config.dart';
import 'data/app_state.dart';
import 'data/audio_store.dart';
import 'data/khatma_state.dart';
import 'data/listen_player.dart';
import 'data/listen_store.dart';
import 'data/listen_service.dart';
import 'data/quran_repository.dart';
import 'data/reminders.dart';
import 'screens/splash_screen.dart';
import 'widgets/listen_bar.dart';

final appState = AppState();

/// The background service for the listening section. Null when the platform
/// refused to start it; the listening screens then simply cannot play.
ListenAudioHandler? listenAudio;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.init();
  await khatmaState
      .init(); // after appState: migrates the old khatma progress once
  await Reminders.I
      .init(); // re-applies the saved daily reminders to the system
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
                colorScheme: ColorScheme.fromSeed(
                    seedColor: const Color(0xFF1B6B4F), brightness: b),
                scaffoldBackgroundColor: b == Brightness.dark
                    ? const Color(0xFF101412)
                    : const Color(0xFFFAF7F0),
              );
          return MaterialApp(
            title: AppConfig.nameEn,
            debugShowCheckedModeBanner: false,
            theme: theme(Brightness.light),
            darkTheme: theme(Brightness.dark),
            themeMode: appState.dark ? ThemeMode.dark : ThemeMode.light,
            // The now-playing bar lives above the navigator, so a file started in
            // «للاستماع فقط» stays visible on every screen until it is closed.
            builder: (context, child) =>
                ListenBarHost(child: child ?? const SizedBox.shrink()),
            home: const SplashScreen(),
          );
        },
      );
}

Future<void> bootstrap() => QuranRepository.load();

/// Keeps the listening bar under every screen while a recording is loaded.
///
/// The bar used to be mounted only inside a sheikh's list, so leaving that
/// screen left the sound playing with nothing on screen to show it. Mounting it
/// once, above the navigator, means every screen shows it and no screen can
/// show it twice.
class ListenBarHost extends StatelessWidget {
  const ListenBarHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ListenPlayer.I,
        builder: (context, _) {
          final p = ListenPlayer.I;
          final t = p.track;
          if (t == null) return child;
          final cid = p.collectionId;
          return Column(
            children: [
              Expanded(child: child),
              // Material is required: the bar's slider lives outside any Scaffold
              // once it is mounted above the navigator.
              Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  top: false,
                  child: ListenBar(
                    title: t.title,
                    position: p.position,
                    duration: p.duration,
                    playing: p.isPlaying,
                    failed: p.failed,
                    endMode: p.endMode,
                    hasNext: p.hasNext,
                    hasPrevious: p.hasPrevious,
                    onPlayPause: () {
                      if (cid != null)
                        p.toggle(cid, t, local: ListenStore.I.fileFor(cid, t));
                    },
                    onNext: () => p.next(),
                    onPrevious: () => p.previous(),
                    onCycleEndMode: p.cycleEndMode,
                    onSeek: (d) => p.seek(d),
                    onClose: () => p.stop(),
                  ),
                ),
              ),
            ],
          );
        },
      );
}
