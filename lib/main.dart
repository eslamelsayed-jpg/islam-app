import 'package:flutter/material.dart';
import 'core/config.dart';
import 'data/app_state.dart';
import 'data/audio_store.dart';
import 'data/khatma_state.dart';
import 'data/quran_repository.dart';
import 'screens/splash_screen.dart';

final appState = AppState();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.init();
  await khatmaState.init(); // after appState: migrates the old khatma progress once
  try {
    await AudioStore.I.init();
  } catch (_) {}
  runApp(const QuranApp());
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          ThemeData theme(Brightness b) {
            final cs = ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: b);
            final light = b == Brightness.light;
            // Light mode follows his Ayah cream page exactly; dark keeps Islam's green and gold.
            return ThemeData(
              useMaterial3: true,
              fontFamily: 'Tajawal',
              fontFamilyFallback: const ['Amiri', 'AmiriQuran'],
              colorScheme: light
                  ? cs.copyWith(surface: const Color(0xFFFFF9F1), onSurface: const Color(0xFF2B2521))
                  : cs,
              scaffoldBackgroundColor:
                  light ? const Color(0xFFFFF9F1) : const Color(0xFF101412),
            );
          }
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
