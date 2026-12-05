# Merge notes
Lineage: quran_app (AppState / QuranRepository / MushafPageView, 15-line mushaf pages).
Base: file-597c6758 (fonts, branding, workflow, tools/generate_quran.py)
+ file-7bc82bb4 lib (Oct 27: downloads, index sheet, search, audio_store)
+ file-e11401a9 lib (Nov 1 v3: audio_controller, khatma, sessions, memorize sheet, khatma_tab, home_screen, main.dart)
+ file-9df58cc7 lib (Nov 2 v4: gapless audio, 45 reciters, azkar, manual khatma mark)
+ file-275ed4dc (newer mushaf_page_view) -> then restyled.
NOT used: file-1d804e2e / file-29669a2a / file-24974660 (islam-main, Riverpod, different architecture);
file-8601c34a / file-e786b8e3 (older azkar files, replaced by v4); file-b3e880c4 (older lib).
Missing: v4 home_screen.dart, khatma_tab.dart, main.dart (v3 versions used); android/ folder (workflow runs flutter create).
Generated here: assets/quran/{quran,tafsir,mushaf}.json via tools/generate_quran.py (114/6236/604 validated).

## Page look (Madinah mushaf, same as the Ayah app)
Verses are drawn with the per-page Madani mushaf glyph fonts (QCF v2, the same layout as the printed 1441 Madinah mushaf):
glyph codes + line breaks in assets/quran/qcf_v2.json (tools/generate_qcf2.py). The 604 fonts (~350 KB each, ~210 MB) are NOT bundled:
the app downloads each page font once from https://verses.quran.com/fonts/quran/hafs/v2/ttf/pN.ttf and caches it
(next/previous pages are pre-fetched). Offline and not yet cached -> the page falls back to the bundled KFGQPC Hafs font.
Quran text files (quran.json / mushaf.json / tafsir.json) are untouched.
