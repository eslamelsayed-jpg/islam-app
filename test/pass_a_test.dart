import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/quran_repository.dart';
import 'package:quran_app/widgets/mushaf_page_view.dart';

Future<void> _font(String family, String path) async {
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
  await l.load();
}

Future<void> warm(ImageProvider p) async {
  final c = Completer<void>();
  final s = p.resolve(ImageConfiguration.empty);
  late ImageStreamListener l;
  l = ImageStreamListener((_, __) { if (!c.isCompleted) c.complete(); }, onError: (e, st) { if (!c.isCompleted) c.complete(); });
  s.addListener(l);
  await c.future.timeout(const Duration(seconds: 10), onTimeout: () {});
  s.removeListener(l);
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
    await QuranRepository.load();
    await _font('KFGQPCHafs', 'assets/fonts/KFGQPC-HafsUthmanic-V30.ttf');
    await _font('AmiriQuran', 'assets/fonts/AmiriQuran-Regular.ttf');
    await _font('Amiri', 'assets/fonts/Amiri-Regular.ttf');
    await _font('Amiri', 'assets/fonts/Amiri-Bold.ttf');
    await _font('HafsSmart', 'assets/fonts/hafs_smart_08.ttf');
    await _font('SuraNames', 'assets/fonts/sura_names.ttf');
  });

  testWidgets('pass A badge dump', (t) async {
    t.view.physicalSize = const Size(720, 1600);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Qcf.debugFontDir = '/tmp/v2fonts';
    MushafFrame.debugPngPath = 'assets/images/surah_frame.png';
    MushafFrame.debugBandPathLight = 'assets/images/surah_band_sepia.png';
    MushafFrame.debugPillDir = 'assets/images';
    await t.runAsync(() async {
      await warm(MushafFrame.image);
      await warm(MushafFrame.band(true));
      await warm(MushafFrame.band(false));
      await warm(MushafFrame.pill(true));
      await warm(MushafFrame.pill(false));
    });
    final pages = File('/tmp/pages.txt').readAsLinesSync().map((e) => int.parse(e.trim())).where((e) => e > 0).toList();
    final out = File(Platform.environment['OUTJSON'] ?? '/tmp/pass_a.jsonl').openWrite();
    for (final p in pages) {
      await t.runAsync(() => Qcf.ensure(p));
      await t.pumpWidget(MaterialApp(
        theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: Brightness.light)),
        home: Scaffold(backgroundColor: const Color(0xFFFFF9F1), body: MushafPageView(page: QuranRepository.pages[p - 1], playingG: null, onTapAyah: (_) {})),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      final list = <Map<String, dynamic>>[];
      double bw = 0, bh = 0;
      void walk(Element e) {
        final w = e.widget;
        if (w is CustomPaint) {
          final pn = w.foregroundPainter ?? w.painter;
          if (pn != null && pn.runtimeType.toString().contains('AyahBadges')) {
            try {
              final rb = e.renderObject as RenderBox?;
              if (rb != null) {
                bw = rb.size.width;
                bh = rb.size.height;
              }
              for (final b in ((pn as dynamic).badges as List)) {
                final r = (b as dynamic).rect;
                if (r == null) continue;
                list.add({
                  'n': (b as dynamic).n as int,
                  'x': (r as Rect).left,
                  'y': (r as Rect).top,
                  'w': (r as Rect).width,
                  'h': (r as Rect).height,
                });
              }
            } catch (_) {}
          }
        }
        e.visitChildren(walk);
      }

      t.binding.rootElement!.visitChildren(walk);
      out.writeln(jsonEncode({'page': p, 'bw': bw, 'bh': bh, 'badges': list}));
      print('PASSA p$p badges=${list.length}');
    }
    await out.close();
  });
}
