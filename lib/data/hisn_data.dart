import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Hisn al-Muslim (Dr. Said bin Ali bin Wahf al-Qahtani), loaded from
/// assets/hisn/hisn_almuslim.json. Text and citations follow the book as published.

class HisnSeg {
  final bool isDhikr; // false = narrator line / instruction (note)
  final String text;
  const HisnSeg(this.isDhikr, this.text);
}

/// One footnote of the book split by its own structure: [fadl] is the virtue/instruction
/// prose, [ref] the citation. Either can be null. The original text is kept in the JSON ("raw")
/// and is never shown.
class HisnSource {
  final String? fadl;
  final String? ref;
  const HisnSource(this.fadl, this.ref);
}

class HisnDhikr {
  final List<HisnSeg> segments;
  final String? repeat; // the repeat line as the book prints it
  final int count; // 1 when the book gives no number
  final List<HisnSource> sources; // the book's footnotes, split into virtue and citation
  const HisnDhikr(this.segments, this.repeat, this.count, this.sources);
}

class HisnChapter {
  final int number; // 0 = the opening section (فضل الذكر), 1..130 numbered chapters
  final String title;
  final List<HisnDhikr> adhkar;
  const HisnChapter(this.number, this.title, this.adhkar);
  bool get hasCounters => number != 0;
}

List<HisnChapter>? _cache;

Future<List<HisnChapter>> loadHisn() async {
  if (_cache != null) return _cache!;
  final raw = await rootBundle.loadString('assets/hisn/hisn_almuslim.json');
  final j = jsonDecode(raw) as Map<String, dynamic>;
  _cache = [
    for (final c in (j['chapters'] as List))
      HisnChapter(
        c['chapter'] as int,
        c['title'] as String,
        [
          for (final a in (c['adhkar'] as List))
            HisnDhikr(
              [
                for (final s in (a['segments'] as List))
                  HisnSeg(s['k'] == 'dhikr', s['t'] as String),
              ],
              a['repeat'] as String?,
              ((a['count'] as int?) ?? 1).clamp(1, 1000),
              [
                for (final x in (a['sources'] as List))
                  HisnSource(x['fadl'] as String?, x['ref'] as String?),
              ],
            ),
        ],
      ),
  ];
  return _cache!;
}
