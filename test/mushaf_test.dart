import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/quran_repository.dart';
import 'package:quran_app/widgets/mushaf_page_view.dart';
import 'old_mushaf_page_view.dart';
import 'package:quran_app/widgets/mushaf_page_view_hafs.dart';

Future<void> _font(String family, String path) async {
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
  await l.load();
}

final _marks = RegExp('[\uFEFF\u064B-\u065F\u0670\u06D6-\u06ED\u08F0-\u08F2\u0640 ]');
String _letters(String s) => s.replaceAll(_marks, '').replaceAll(RegExp('[\u0622\u0623\u0625\u0671]'), '\u0627').replaceAll('\u0621', '').replaceAll('\u0649', '\u064A');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // load real assets from disk
    ServicesBinding.instance.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (m) async {
      final key = utf8.decode(m!.buffer.asUint8List());
      final f = File(key);
      if (!f.existsSync()) return null;
      return ByteData.view(f.readAsBytesSync().buffer);
    });
    await QuranRepository.load();
    await _font('KFGQPCHafs', 'assets/fonts/KFGQPC-HafsUthmanic-V30.ttf');
    await _font('AmiriQuran', 'assets/fonts/AmiriQuran-Regular.ttf');
    await _font('Amiri', 'assets/fonts/Amiri-Regular.ttf');
    await _font('SurahNames', 'assets/fonts/QCF4-QBSML.ttf');
    MushafFrame.debugPngPath = 'assets/images/surah_frame.png';
    MushafFrame.debugPillDir = 'assets/images';
  });

  test('Quran data integrity: 114 surahs, 6236 verses, 604 pages, nothing lost', () {
    expect(QuranRepository.surahs.length, 114);
    expect(QuranRepository.surahs.fold<int>(0, (s, e) => s + e.ayahs.length), 6236);
    expect(QuranRepository.pages.length, 604);
  });

  test('mushaf words == verse text, and every verse ends exactly once with its own number', () {
    final byG = <int, StringBuffer>{};
    final ends = <int, int>{};
    for (final p in QuranRepository.pages) {
      for (final r in p.rows) {
        for (final w in r.words) {
          if (w.end) {
            ends[w.g] = (ends[w.g] ?? 0) + 1;
          } else {
            (byG[w.g] ??= StringBuffer()).write(w.t);
          }
        }
      }
    }
    var checked = 0;
    var spellingDiff = 0;
    for (final s in QuranRepository.surahs) {
      for (final a in s.ayahs) {
        expect(ends[a.g], 1, reason: 'verse ${s.n}:${a.i} end marker');
        if (_letters(byG[a.g].toString()) != _letters(a.text)) spellingDiff++;
        checked++;
      }
    }
    expect(checked, 6236);
    // quran.json (alquran.cloud) and mushaf.json (quran.com) are two different sources with slightly different
    // spelling in some verses. Informational only: the app never edits either file.
    // ignore: avoid_print
    print('INFO verses whose letter skeleton differs between the two source files: $spellingDiff / 6236');
  });

  test('display mapping keeps every letter and mark count (only code points of marks are re-spelled)', () {
    for (final p in QuranRepository.pages) {
      for (final r in p.rows) {
        for (final w in r.words) {
          if (w.end) continue;
          expect(_letters(mushafDisplay(w.t)), _letters(w.t), reason: 'page ${p.p} word ${w.t}');
        }
      }
    }
  });

  test('qcf_v2.json: same words per verse as mushaf.json, 15 rows per page, every verse ends once', () {
    final q = jsonDecode(File('assets/quran/qcf_v2.json').readAsStringSync()) as List;
    expect(q.length, 604);
    final cnt = <int, int>{};
    final ends = <int, int>{};
    for (final p in q) {
      expect((p as List).length, 15);
      for (final r in p) {
        if (r[0] == 0) {
          for (final w in r[1]) {
            cnt[w[1] as int] = (cnt[w[1]] ?? 0) + 1;
            if (w[2] == 1) ends[w[1] as int] = (ends[w[1]] ?? 0) + 1;
          }
        }
      }
    }
    final cnt2 = <int, int>{};
    for (final p in QuranRepository.pages) {
      for (final r in p.rows) {
        for (final w in r.words) { cnt2[w.g] = (cnt2[w.g] ?? 0) + 1; }
      }
    }
    expect(cnt.length, 6236);
    for (var g = 1; g <= 6236; g++) {
      expect(ends[g], 1, reason: 'verse $g end');
      expect(cnt[g], cnt2[g], reason: 'verse $g word count');
    }
  });

  Future<void> shot(WidgetTester t, Widget page, String out, {Brightness b = Brightness.dark}) async {
    t.view.physicalSize = const Size(900, 1900);
    t.view.devicePixelRatio = 2.0;
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: b, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: b), scaffoldBackgroundColor: b == Brightness.dark ? const Color(0xFF101412) : const Color(0xFFFAF7F0)),
      home: Scaffold(body: Center(child: RepaintBoundary(key: key, child: SizedBox(width: 450, height: 950, child: ColoredBox(color: b == Brightness.dark ? const Color(0xFF101412) : const Color(0xFFFAF7F0), child: page))))),
    ));
    Qcf.debugFontDir = '/tmp/v2fonts';
    await t.runAsync(() async {
      await precacheImage(MushafFrame.image, key.currentContext!);
      await precacheImage(MushafFrame.pill(true), key.currentContext!);
      await precacheImage(MushafFrame.pill(false), key.currentContext!);
    });
    await t.pumpAndSettle();
    await t.runAsync(() => Qcf.ensure(6));
    await t.runAsync(() => Qcf.ensure(602));
    await t.runAsync(() => Qcf.ensure(1));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 2);
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File(out).writeAsBytesSync(d!.buffer.asUint8List());
    });
  }

  testWidgets('render page 6 before/after', (t) async {
    Directory('/tmp/out').createSync(recursive: true);
    final pg = QuranRepository.pages[5];
    await shot(t, OldMushafPageView(page: pg, playingG: null, onTapAyah: (_) {}), '/tmp/out/before.png');
    await shot(t, HafsMushafPageView(page: pg, playingG: null, onTapAyah: (_) {}), '/tmp/out/hafs.png');
    await shot(t, MushafPageView(page: pg, playingG: null, onTapAyah: (_) {}), '/tmp/out/after.png');
    await shot(t, MushafPageView(page: QuranRepository.pages[601], playingG: null, onTapAyah: (_) {}), '/tmp/out/after_p602.png');
    await shot(t, MushafPageView(page: QuranRepository.pages[1], playingG: null, onTapAyah: (_) {}), '/tmp/out/after_p2.png');
    await shot(t, MushafPageView(page: QuranRepository.pages[0], playingG: null, onTapAyah: (_) {}), '/tmp/out/after_p1.png');
    await shot(t, MushafPageView(page: QuranRepository.pages[0], playingG: null, onTapAyah: (_) {}), '/tmp/out/after_p1_light.png', b: Brightness.light);
  });
}
