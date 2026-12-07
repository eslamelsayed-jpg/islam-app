import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/listen_service.dart' show ListenEndMode;
import 'package:quran_app/widgets/listen_bar.dart';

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
      scaffoldBackgroundColor: b == Brightness.dark ? const Color(0xFF101412) : const Color(0xFFFAF7F0),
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
    for (final e in ListenEndMode.values) {
      testWidgets('listen bar $mode ${e.name}', (t) async {
        t.view.physicalSize = const Size(1080, 1600);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);

        final k = GlobalKey();
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(dark ? Brightness.dark : Brightness.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: RepaintBoundary(
                  key: k,
                  child: SizedBox(
                    width: 540,
                    child: ListenBar(
                      title: 'سورة الزمر',
                      position: const Duration(minutes: 2, seconds: 14),
                      duration: const Duration(minutes: 3, seconds: 10),
                      playing: true,
                      failed: false,
                      endMode: e,
                      hasNext: true,
                      hasPrevious: true,
                      onPlayPause: () {},
                      onNext: () {},
                      onPrevious: () {},
                      onCycleEndMode: () {},
                      onSeek: (_) {},
                      onClose: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        ));
        await t.pump();
        await _shot(t, k, 'listen_bar_${e.name}_$mode');
      });
    }
  }
}
