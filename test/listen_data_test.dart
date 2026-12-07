import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/listen_data.dart';

/// Diacritics and alef forms differ between the older rows and mp3quran's list,
/// so names are compared on their bare letters.
String _bare(String s) {
  var t = s.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
  t = t.replaceAll('أ', 'ا').replaceAll('إ', 'ا').replaceAll('آ', 'ا');
  return t.replaceAll('ى', 'ي').replaceAll('ة', 'ه');
}

void main() {
  test('every collection is internally consistent', () {
    final ids = <String>{};
    for (final c in ListenLibrary.all) {
      expect(ids.add(c.id), isTrue, reason: 'duplicate collection id ${c.id}');
      expect(c.tracks, isNotEmpty, reason: '${c.id} has no rows');
      final keys = <String>{};
      for (final t in c.tracks) {
        expect(keys.add(t.id), isTrue, reason: 'duplicate row ${t.id} in ${c.id}');
        final u = Uri.tryParse(t.url);
        expect(u, isNotNull, reason: 'bad url in ${c.id}');
        expect(u!.hasScheme && (u.scheme == 'http' || u.scheme == 'https'), isTrue,
            reason: 'not absolute http(s): ${t.url}');
        expect(u.path, isNot(contains(' ')), reason: 'unencoded space: ${t.url}');
        expect(t.title.trim(), isNotEmpty, reason: 'empty title in ${c.id}');
        if (c.clips) {
          expect(t.sourceTitle, isNotNull, reason: 'clip without its source title in ${c.id}');
          expect(t.sourceTitle, isNot(contains('\n')));
        } else {
          expect(t.surah, inInclusiveRange(1, 114), reason: 'surah out of range in ${c.id}');
        }
      }
    }
  });

  test('numbered collections run in mushaf order and agree with surahNames', () {
    for (final c in ListenLibrary.all.where((c) => !c.clips)) {
      final ns = c.tracks.map((t) => t.surah).toList();
      final sorted = [...ns]..sort();
      expect(ns, sorted, reason: '${c.id} is not in mushaf order');
      expect(ns.toSet().length, ns.length, reason: '${c.id} repeats a surah');
      for (final t in c.tracks) {
        expect(_bare(t.name), _bare(ListenLibrary.surahNames[t.surah - 1]),
            reason: '${c.id} name mismatch at ${t.surah}');
      }
    }
  });

  test('the 114 collections really carry 114 rows', () {
    final full = ListenLibrary.all.where((c) => !c.clips && c.tracks.length == 114);
    expect(full.length, greaterThanOrEqualTo(13));
    for (final c in full) {
      expect(c.tracks.first.surah, 1);
      expect(c.tracks.last.surah, 114);
    }
  });
}
