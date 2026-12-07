import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_app/data/quran_repository.dart';
import 'package:quran_app/screens/search_screen.dart';

Future<void> _font(String family, String path) async {
  final f = File(path);
  if (!f.existsSync()) return;
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await l.load();
}

ThemeData _theme(Brightness b) => ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      fontFamilyFallback: const ['Amiri', 'AmiriQuran'],
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: b),
      scaffoldBackgroundColor: b == Brightness.dark ? const Color(0xFF101412) : const Color(0xFFFFF9F1),
    );

Future<void> _shot(WidgetTester t, GlobalKey k, String name) async {
  await t.pump(const Duration(milliseconds: 16));
  await t.runAsync(() async {
    final b = k.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final d = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
  });
}

Future<void> _render(WidgetTester t, String query, Brightness b, String name) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(720, 1600);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final k = GlobalKey();
  await t.pumpWidget(RepaintBoundary(
    key: k,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _theme(b),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: const SafeArea(child: SearchScreen()),
          bottomNavigationBar: NavigationBar(
            selectedIndex: 1,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'السور'),
              NavigationDestination(icon: Icon(Icons.search), label: 'البحث'),
              NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'المحفوظات'),
              NavigationDestination(icon: Icon(Icons.flag_outlined), selectedIcon: Icon(Icons.flag), label: 'الختمة'),
              NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
            ],
          ),
        ),
      ),
    ),
  ));
  await t.pump();
  await t.enterText(find.byType(TextField), query);
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
  await _shot(t, k, name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranRepository.load();
    ServicesBinding.instance.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (m) async {
      final key = utf8.decode(m!.buffer.asUint8List());
      final f = File(key);
      if (!f.existsSync()) return null;
      return ByteData.view(f.readAsBytesSync().buffer);
    });
    await _font('Tajawal', 'assets/fonts/Tajawal-Regular.ttf');
    await _font('Tajawal', 'assets/fonts/Tajawal-Medium.ttf');
    await _font('Tajawal', 'assets/fonts/Tajawal-Bold.ttf');
    await _font('Amiri', 'assets/fonts/Amiri-Regular.ttf');
    await _font('AmiriQuran', 'assets/fonts/AmiriQuran-Regular.ttf');
    await _font('MaterialIcons', '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });

  testWidgets('search tab, surah name, dark', (t) async {
    await _render(t, 'الزمر', Brightness.dark, 'search_zumar_dark');
  });

  testWidgets('search tab, surah name, light', (t) async {
    await _render(t, 'الزمر', Brightness.light, 'search_zumar_light');
  });

  testWidgets('search tab, word with many verses, dark', (t) async {
    await _render(t, 'يوسف', Brightness.dark, 'search_yusuf_dark');
  });
}
