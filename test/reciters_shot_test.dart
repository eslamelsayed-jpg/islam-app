import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_app/data/reciters.dart';
import 'package:quran_app/screens/reciters_screen.dart';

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

/// Seeds the availability map directly and blocks the live check, so the render is
/// deterministic and never touches the network.
void _seed({bool allDead = false, List<String> deadIds = const []}) {
  Reciters.checked.clear();
  Reciters.attempted.clear();
  for (final r in Reciters.all) {
    Reciters.attempted.add(r.id);
    Reciters.checked[r.id] = !(allDead || deadIds.contains(r.id));
  }
  Reciters.verifying = true; // makes the screen's own verifyAll() return at once
}

Future<void> _pump(WidgetTester t, GlobalKey k, Brightness b, {Size size = const Size(720, 1600)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: k,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _theme(b),
      home: const Directionality(textDirection: TextDirection.rtl, child: RecitersScreen()),
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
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

  // The regression itself: every source check fails, the list must still hold every edition.
  // Rendered on a tall viewport so all 43 rows are really built and countable.
  testWidgets('all 43 editions are listed when every source check failed', (t) async {
    SharedPreferences.setMockInitialValues({});
    _seed(allDead: true);
    final k = GlobalKey();
    await _pump(t, k, Brightness.light, size: const Size(720, 12000));

    expect(Reciters.all.length, 43);
    expect(Reciters.usable.length, 43); // nothing filtered out
    expect(find.byType(ListTile), findsNWidgets(43));
    expect(find.textContaining('أُخفيت'), findsNothing);
    expect(find.text('لا توجد نتائج'), findsNothing);
    Reciters.verifying = false;
  });

  testWidgets('unreachable editions stay in the list, marked, in light', (t) async {
    SharedPreferences.setMockInitialValues({});
    _seed(deadIds: ['ev.Husary_128kbps', 'ev.Husary_128kbps_Mujawwad', 'ev.Muhammad_Ayyoub_128kbps']);
    final k = GlobalKey();
    await _pump(t, k, Brightness.light);

    expect(find.textContaining('مصدر ٣ نسخة غير متاح'), findsOneWidget);
    expect(find.textContaining('المصدر غير متاح الآن'), findsWidgets);
    await _shot(t, k, 'reciters_marked_light');
    Reciters.verifying = false;
  });

  testWidgets('unreachable editions stay in the list, marked, in dark', (t) async {
    SharedPreferences.setMockInitialValues({});
    _seed(deadIds: ['ev.Husary_128kbps', 'ev.Husary_128kbps_Mujawwad', 'ev.Muhammad_Ayyoub_128kbps']);
    final k = GlobalKey();
    await _pump(t, k, Brightness.dark);
    await _shot(t, k, 'reciters_marked_dark');
    Reciters.verifying = false;
  });
}
