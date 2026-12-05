# v8 — v5 project, footer only

## Base
This build **is the v5 project** (`/tmp/v5` lib, assets, test). The only rendering change is the
bottom footer. Pixel diff of v8 against a v5 render, same harness, same data:

| page | differing region |
|---|---|
| 1 light / dark | y 1787–1829 only (the footer) |
| 2 light / dark | y 1787–1829 only |
| 602 light / dark | y 1787–1829 only |

Every other pixel of every sampled page is identical to v5: top banner (ornament image + name),
medallions, header, spacing, colours, fonts, basmala image.

## The one change
The footer (`_PagePill` in `lib/widgets/mushaf_page_view.dart`) is no longer the v5 ornament
cartouche. It is a plain plate, drawn in code, no image asset:

- a thin rounded rectangle (1 px line, radius 0.34 x height), no ornament, no side leaves
- line colour follows the theme: tan `#A8854F` in light, gold in dark
- page where a juz/hizb starts: two cells, page number in the right cell and `الحزب n` in the
  left one, with a hairline divider between them
- every other page: one cell, page number centred, no empty cell
- size: 136 x 28.9 logical px (30.3% of the page width, matching Ayah's 218 of 720); number
  19.2 pt, hizb label 16.3 pt

The page number is fully inside its cell on every page, including the 3-digit pages 100-604.
The top banner, medallions, header, spacing, colours, fonts and basmala are v5's, untouched.

## Data fixes (not text changes)
Two gaps in `assets/quran/qcf_v2.json` were filled from `assets/quran/mushaf.json`:

- 22 pages had no surah-banner row, so the surah name never rendered: 77, 208, 332, 342, 350,
  367, 377, 415, 418, 446, 453, 499, 507, 526, 549, 556, 558, 585, 587, 591, 595, 597.
- 2 pages (585, 591) had no basmala row.

Quran text, diacritics and verse numbers are untouched.

## Verification
```
flutter test test/mushaf_test.dart --plain-name 'verify range'    # FROM / TO env vars
```
**604 pages x 2 themes = 1208 checks, 0 flags.** Each check asserts: no layout exception, the
only images on the page are the banner ornament and the basmala (the footer is drawn, not an
image), the page number is real text, and one surah name per banner. `flutter analyze`: 0 errors.

## Caveats
- No APK: no Android SDK here, and nothing ran on a device.
- QCF per-page fonts (604 files) download on first view and are cached; offline falls back to
  the bundled KFGQPC Hafs face.
