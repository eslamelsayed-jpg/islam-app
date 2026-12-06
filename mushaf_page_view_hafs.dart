import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/quran_repository.dart';
import '../main.dart';
import 'logo_mark.dart'; // defines kGold

const _basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

// ───────────────────── Mushaf typography (Madina-mushaf look) ─────────────────────
// Font: KFGQPC Hafs Uthmanic Script V3.0, King Fahd Complex for the Printing of the Holy Quran.
// Bundled UNMODIFIED, as the licence requires (see assets/fonts/KFGQPC-LICENSE.txt).
const String kMushafFont = 'KFGQPCHafs';

/// Every row is stretched to the full page width (like the printed mushaf): the font size of a
/// row is whatever makes its words fill the width. Short rows (end of a surah) keep the page's
/// normal size and are centred instead of being blown up.
const double _kMaxGrowOverMedian = 1.12;
const double _kSideGap = 8.0; // left/right page padding
const int _kBaseLines = 15;

/// DISPLAY ONLY. The stored text (assets/quran/*.json) is never modified. The data file spells a few
/// marks with code points that the KFGQPC font draws differently (e.g. U+06DF would show as a filled
/// dot). These are the same marks written the KFGQPC way; no letter is added, removed or reordered.
String mushafDisplay(String s) => s
    .replaceAll('\u064B\u06ED', '\u08F0')
    .replaceAll('\u064C\u06ED', '\u08F1')
    .replaceAll('\u064D\u06E2', '\u08F2')
    .replaceAllMapped(RegExp('[\u0652\u06DF]'), (m) => m[0] == '\u0652' ? '\u06E1' : '\u0652')
    .replaceAll('\u0622', '\u0627\u0653'); // آ == ا + ٓ (canonically equivalent; the font has no precomposed آ)

/// Verse-end marker: the font draws U+06DD + digits as the circled verse number.
String _endMarker(String stored) =>
    '\u06DD${stored.replaceAll(RegExp('[^\u0660-\u0669]'), '')}';

String _wordText(MWord w) => w.end ? _endMarker(w.t) : mushafDisplay(w.t);

TextStyle _quranStyle(double fs, Color color) => TextStyle(
      fontFamily: kMushafFont,
      fontSize: fs,
      height: 1.45,
      leadingDistribution: TextLeadingDistribution.even,
      color: color,
    );

class _Fit {
  final double median;
  final List<double> fs; // per row; 0 = not a text row
  final List<bool> centered;
  _Fit(this.median, this.fs, this.centered);
}

/// One printed Madani mushaf page: header (surah / juz), up to 15 lines, footer (page number).
class HafsMushafPageView extends StatelessWidget {
  final MPage page;
  final int? playingG;
  final void Function(int g) onTapAyah;
  const HafsMushafPageView({super.key, required this.page, required this.playingG, required this.onTapAyah});

  static final Map<String, _Fit> _cache = {};

  _Fit _fit(double w) {
    final key = '${page.p}_${w.round()}';
    return _cache.putIfAbsent(key, () {
      final raw = <double>[];
      for (final r in page.rows) {
        if (r.kind != 0) { raw.add(0); continue; }
        final tp = TextPainter(
          text: TextSpan(text: r.words.map(_wordText).join(' '), style: _quranStyle(100, Colors.black)),
          textDirection: TextDirection.rtl,
          textScaler: TextScaler.noScaling,
        )..layout();
        raw.add(100 * (w * .995) / tp.width);
      }
      final sorted = raw.where((e) => e > 0).toList()..sort();
      final cap = w * (page.p <= 2 ? .073 : .066);
      final med = math.min(sorted.isEmpty ? 24.0 : sorted[sorted.length ~/ 2], cap);
      final fs = <double>[];
      final cen = <bool>[];
      for (final f in raw) {
        final short = f > med * _kMaxGrowOverMedian;
        fs.add(f == 0 ? 0 : (short ? med : f));
        cen.add(short);
      }
      return _Fit(med, fs, cen);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final surah = QuranRepository.surahs[page.surah - 1];
    final meta = TextStyle(fontFamily: 'Amiri', fontSize: 15, color: cs.onSurface.withOpacity(.6));
    final mq = MediaQuery.of(context);
    // The mushaf is a fixed layout: the system "font size" setting must not change it.
    return MediaQuery(
      data: mq.copyWith(textScaler: TextScaler.noScaling),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 6),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_kSideGap, 4, _kSideGap, 4),
          child: Column(children: [
            SizedBox(
              height: 26,
              child: Row(children: [
                Text('${arabicNum(surah.n)}  ${surah.name}', style: meta),
                const Spacer(),
                Text('الجزء ${arabicNum(page.juz)}', style: meta),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (ctx, c) {
                final slots = page.rows.isEmpty ? _kBaseLines : page.rows.length;
                final lineH = c.maxHeight / slots;
                final fit = _fit(c.maxWidth);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < page.rows.length; i++)
                      SizedBox(height: lineH, width: c.maxWidth, child: _row(ctx, page.rows[i], fit, i, c.maxWidth, lineH)),
                  ],
                );
              }),
            ),
            SizedBox(height: 24, child: Center(child: Text(arabicNum(page.p), style: meta.copyWith(fontSize: 16)))),
          ]),
        ),
      ),
    );
  }

  Widget _row(BuildContext ctx, MRow r, _Fit fit, int idx, double w, double lineH) {
    final cs = Theme.of(ctx).colorScheme;
    switch (r.kind) {
      case 1: // surah header
        return Container(
          margin: EdgeInsets.symmetric(vertical: lineH * .06),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: kGold.withOpacity(.12),
            border: Border.all(color: kGold, width: 1.4),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(QuranRepository.surahs[r.surah - 1].name,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.w700,
                fontSize: math.min(fit.median * 1.05, lineH * .42),
                height: 1.2,
                color: cs.onSurface,
              )),
        );
      case 2: // basmala
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(mushafDisplay(_basmala), style: _quranStyle(fit.median, cs.onSurface)),
          ),
        );
      case 3: // blank line
        return const SizedBox.shrink();
    }
    // never let a short line grow taller than its row, or the glyphs get clipped
    final fs = math.min(fit.fs[idx], lineH * .74);
    final centered = fit.centered[idx];
    return Center(
      child: Row(
        textDirection: TextDirection.rtl,
        mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
        children: [
          for (final wd in r.words)
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => onTapAyah(wd.g),
              child: Container(
                padding: centered ? EdgeInsets.symmetric(horizontal: fs * .12) : null,
                color: wd.g == playingG ? cs.primary.withOpacity(.2) : null,
                child: Text(
                  _wordText(wd),
                  softWrap: false,
                  style: _quranStyle(fs, wd.end ? _endColor(cs, wd.g) : cs.onSurface),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _endColor(ColorScheme cs, int g) => appState.bookmarkColorOf(g) ?? kGold;
}
