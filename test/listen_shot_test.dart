import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_app/screens/listen_screen.dart';
import 'package:quran_app/screens/listen_sheikh_screen.dart';

Future<void> _font(String family, String path) async {
  final f = File(path);
  if (!f.existsSync()) return;
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await l.load();
}

ThemeData _theme(Brightness b) => ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      fontFamilyFallback: const ['Amiri'],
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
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
    await _font('MaterialIcons', '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('listen section $mode', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(720, 1600);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);

      final k = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
        key: k,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(dark ? Brightness.dark : Brightness.light),
          home: const Directionality(textDirection: TextDirection.rtl, child: ListenScreen()),
        ),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      await _shot(t, k, 'listen_sheikhs_$mode');

      final k2 = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
        key: k2,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(dark ? Brightness.dark : Brightness.light),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: ListenSheikhScreen(collectionId: 'ali-jaber'),
          ),
        ),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      await _shot(t, k2, 'listen_ali_$mode');

      // scroll to the end so the source line is visible
      for (var i = 0; i < 12; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, -400));
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 32));
      await _shot(t, k2, 'listen_ali_end_$mode');
    });
  }
}
