import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/hijri.dart';
import 'package:quran_app/screens/hijri_calendar_screen.dart';

Future<void> _font(String family, String path) async {
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _font('Tajawal', 'assets/fonts/Tajawal-Regular.ttf');
    await _font('Amiri', 'assets/fonts/Amiri-Regular.ttf');
    final icons = '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    if (File(icons).existsSync()) await _font('MaterialIcons', icons);
  });

  test('Umm al-Qura conversion matches known dates', () {
    final h = HijriDate.fromGregorian(DateTime(2026, 12, 5));
    expect([h.y, h.m, h.d], [1448, 6, 25]);

    final ramadan = HijriDate.fromGregorian(DateTime(2026, 2, 18));
    expect([ramadan.y, ramadan.m, ramadan.d], [1447, 9, 1]);

    final eid = HijriDate(1447, 10, 1).gregorian;
    expect([eid.year, eid.month, eid.day], [2026, 3, 20]);

    final hijraNewYear = HijriDate(1448, 1, 1).gregorian;
    expect([hijraNewYear.year, hijraNewYear.month, hijraNewYear.day], [2026, 6, 16]);
  });

  test('every day round-trips over the whole bundled range', () {
    var day = DateTime(1980, 1, 1);
    final end = DateTime(2077, 6, 1);
    var n = 0;
    while (day.isBefore(end)) {
      final h = HijriDate.fromGregorian(day);
      final back = h.gregorian;
      expect([back.year, back.month, back.day], [day.year, day.month, day.day],
          reason: 'round trip failed at $day -> $h');
      expect(h.d >= 1 && h.d <= h.length, isTrue, reason: 'day out of month at $day -> $h');
      day = day.add(const Duration(days: 1));
      n++;
    }
    expect(n, greaterThan(35000));
  });

  test('month lengths stay 29 or 30 and years stay 354/355', () {
    for (var y = HijriDate.firstYear; y <= HijriDate.lastYear; y++) {
      var total = 0;
      for (var m = 1; m <= 12; m++) {
        final l = HijriDate.monthLength(y, m);
        expect(l == 29 || l == 30, isTrue);
        total += l;
      }
      expect(total >= 353 && total <= 355, isTrue, reason: 'year $y has $total days');
    }
  });

  test('occasions land on the right days', () {
    expect(occasionOf(const HijriDate(1448, 9, 1)), 'أول رمضان');
    expect(occasionOf(const HijriDate(1448, 10, 1)), 'عيد الفطر');
    expect(occasionOf(const HijriDate(1448, 12, 10)), 'عيد الأضحى');
    expect(occasionOf(const HijriDate(1448, 12, 9)), 'يوم عرفة');
    expect(occasionOf(const HijriDate(1448, 6, 25)), isNull);
  });

  testWidgets('render the Hijri calendar screen', (t) async {
    t.view.physicalSize = const Size(900, 1900);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);

    Future<void> shot(Brightness b, String out) async {
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Tajawal',
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: b),
          scaffoldBackgroundColor: b == Brightness.dark ? const Color(0xFF101412) : const Color(0xFFFAF7F0),
        ),
        home: RepaintBoundary(key: key, child: const HijriCalendarScreen()),
      ));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final rb = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await rb.toImage(pixelRatio: 2);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File(out).writeAsBytesSync(d!.buffer.asUint8List());
      });
    }

    await shot(Brightness.dark, '/tmp/out/hijri_dark.png');
    await shot(Brightness.light, '/tmp/out/hijri_light.png');
  });
}
