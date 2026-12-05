# v6 — دوائر أرقام الآيات + الترويسة

## ما تغيّر
1. **دوائر أرقام الآيات**: صار خلف كل رقم قرص ممتلئ بلون مقيس من صوره
   (#8B8A88 في الفاتح، #2A2A2E في الداكن)، والحلية المحيطة بالرقم تبقى بلون الحبر.
   الرسم عبر `_MarkerDiscs` داخل `lib/widgets/mushaf_page_view.dart`.
2. **الترويسة**: صغرت إلى 13.5 وارتفعت لتبدأ عند 6.5% من الصفحة مثل صوره،
   بلون ذهبي (#A8854F) في الفاتح ولون الحبر في الداكن.
3. **حلية الصفحة السفلية**: ارتفعت لتقع عند ~91% من الصفحة مثل صوره.
4. **مقاس الخط**: خُفّض قليلًا ليطابق عرض أسطره (0.062 من عرض الصفحة، و0.063 في أول صفحتين).

## ما بقي مختلفًا
- خط الترويسة Amiri، وخطه قريب لكن الوزن مختلف قليلًا.
- الإطار والبسملة مقتطعان من صورة 720 px، فأنعم من رسمه المتجه.
- رقم الآية عندنا بلون الحبر داخل قرص رمادي؛ عنده الرقم بلون الورق (فرق بسيط في اللون فقط).
- لم يُجرَّب على جهاز حقيقي.

## v6b - verse medallions

The verse medallions are no longer a circle drawn behind the number. The geometry comes from the
page font itself: the marker glyph (U+FC45 in the QCF v2 page fonts) has an ink width equal to its
advance and an ink height of 1.217 x advance, with its ink centre 0.059 x advance below the
line-box centre. The fill is an oval sized and placed from those measurements and painted under the
glyph, so the rosette and its flourishes stay visible on top.

The text is now painted by the same TextPainter that supplies the medallion geometry (the visible
Text widget is kept transparent, only for per-word taps), so the fill cannot drift from the glyph.

Fill colours: light #8B8A88, dark #2A2A2E.

## v7 - chrome is real text and vector, no bitmap crops

- Surah banner: the name is now a SelectableText ('سورة <name>') in Amiri Quran over a vector
  arabesque frame drawn by _BannerFrame (double rule, end pieces, side brackets). No image.
- Basmala: a real Text of the printed-mushaf ligature U+FDFD in Amiri Quran, 56.6% of the page
  width. No image.
- Page pill: vector _PillFrame (thin double gold line, arabesque leaf ends) with the numerals as
  Text. Measured from his page 602: 93 x 36 px in a 720 px page.
- Verse medallions: no fill at all. The rosette is drawn in the ornament colour as part of the
  verse text: gold #A8854F in the cream theme, the ink colour on the dark theme.
- No assets/images crop is used by the mushaf chrome any more (the PNGs stay in the bundle for the
  old fallback view).
