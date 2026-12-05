# v4 — Ayah-style surah banner + Hijri calendar

## 1. Surah banner (سورة …) — now traced from the Ayah screenshots
The ornament is no longer drawn by hand. It is the actual frame from his Ayah
screenshot, extracted and rebuilt as an asset:

- Source: his page-602 screenshot (`image-14c3a94d.jpg`) and page-1
  (`image-62931c29.jpg`), banner crop 696×82 px at 720 px page width.
- Pipeline (`tools/trace_frame.py`): luminance → alpha mask → the left half is
  mirrored onto the right (the frame is symmetric, so this removes JPEG noise)
  → the surah-name area is erased, leaving an empty cartouche → 4× bicubic
  upscale + smoothstep → `assets/images/surah_frame.png` (2784×328, white +
  alpha).
- In the app the PNG is tinted with `kGold` (0xFFD9B66A) through a
  `ColorFilter`, so the whole ornament is Islam gold, and it stretches to 97%
  of the page width like Ayah's.
- An SVG trace was attempted too (potrace); the raster asset was kept because
  the traced vector was heavier and no better at this size.

## 2. Surah name — the real calligraphic glyphs
Ayah's name is a glyph font, not text. It is the King Fahd Complex surah-header
font: **QCF4_QBSML** (the QCF v4 Bismillah / surah-header font).

- Bundled at `assets/fonts/QCF4-QBSML.ttf` as family `SurahNames`.
- The glyph for surah N is `U+F100 + (N-1)` (style A; style B is `U+F1F8 + N-1`).
  The glyph already contains "سُورَةُ" above the name with its tashkeel, exactly
  as in his screenshots.
- Nothing is typed as Arabic text, so there is no shaping or tashkeel drift.

## 3. Hijri calendar screen (new)
`lib/screens/hijri_calendar_screen.dart`, reached from the home list
("التقويم الهجري") next to الأذكار.

- Method: **Umm al-Qura** (the official Saudi calendar), computed from a
  bundled month table in `lib/data/hijri.dart` — 101 years, 1400–1500 AH,
  one 12-bit mask per year, epoch 1 Muharram 1400 = 1979-11-20. No network, no
  assets to download, works offline forever.
- Accuracy: matches the official Umm al-Qura table day for day (the table is
  the one used by the `hijridate`/`ummalqura` reference implementation). It can
  differ by ±1 day from a local moon sighting, which is stated on the screen.
- Screen: today card, month paging, weekday grid, today highlighted, occasion
  dots, occasion list, selected-day detail (Hijri + Gregorian).
- Occasions: رأس السنة، عاشوراء، المولد النبوي، الإسراء والمعراج، أول رمضان،
  ليلة القدر، عيد الفطر، يوم عرفة، عيد الأضحى، أيام التشريق.
- Optional online cross-check button ("تحقق من تقويم الإنترنت", aladhan.com).
  It only compares and reports agreement or a one-day difference; if there is
  no connection it says so and the local calendar keeps working.

## 4. Tests
`test/hijri_test.dart` — conversion against known dates, full round-trip of
every day 1980→2077 (~35k days), month lengths 29/30, year lengths 353–355,
occasions, plus a render of the screen.
`test/mushaf_test.dart` — unchanged checks, now also loads the surah-name font
and the frame asset.
`flutter analyze`: 0 errors (only deprecation infos).

## 5. Page-number pill
Also traced from his screenshot (`image-62931c29.jpg`, bottom-right pill): ornate
ends and the inner divider kept, the numbers erased, two variants
(`assets/images/page_pill_one.png` without the hizb cell, `page_pill_two.png`
with it), tinted gold like the frame. The page number and "الحزب N" are drawn
inside it in Amiri.
