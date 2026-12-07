import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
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

  testWidgets('render pages', (t) async {
    final env = Platform.environment;
    final dark = (env['MODE'] ?? 'light') == 'dark';
    final hide = (env['HIDE_BADGES'] ?? '0') == '1';
    final px = double.parse(env['PIXRATIO'] ?? '2');
    final outdir = env['OUTDIR'] ?? '/tmp/out/passB_light';
    final start = int.parse(env['START'] ?? '1');
    final end = int.parse(env['END'] ?? '604');
    MushafFrame.debugHideBadges = hide;
    t.view.physicalSize = const Size(720, 1600);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Qcf.debugFontDir = '/tmp/v2fonts';
    MushafFrame.debugPngPath = 'assets/images/surah_frame.png';
    MushafFrame.debugBandPathLight = 'assets/images/surah_band_sepia.png';
    MushafFrame.debugBandPath = 'assets/images/surah_band.png';
    MushafFrame.debugPillDir = 'assets/images';
    await t.runAsync(() async {
      await warm(MushafFrame.image);
      await warm(MushafFrame.band(true));
      await warm(MushafFrame.band(false));
      await warm(MushafFrame.pill(true));
      await warm(MushafFrame.pill(false));
    });
    Directory(outdir).createSync(recursive: true);
    final listEnv = env['PAGES'];
    final list = listEnv == null || listEnv.isEmpty
        ? [for (var i = start; i <= end; i++) i]
        : listEnv.split(',').map((e) => int.parse(e.trim())).toList();
    for (final p in list) {
      await t.runAsync(() => Qcf.ensure(p));
      final k = GlobalKey();
      await t.pumpWidget(MaterialApp(
        theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B6B4F), brightness: dark ? Brightness.dark : Brightness.light)),
        home: RepaintBoundary(
            key: k,
            child: Scaffold(
                backgroundColor: dark ? null : const Color(0xFFFFF9F1),
                body: MushafPageView(page: QuranRepository.pages[p - 1], playingG: null, onTapAyah: (_) {}))),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      await t.runAsync(() async {
        final b = k.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: px);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$outdir/p$p.png').writeAsBytesSync(d!.buffer.asUint8List());
      });
      if (p % 25 == 0) print('RENDERED $p');
    }
    print('DONE $start-$end -> $outdir');
  });
}
