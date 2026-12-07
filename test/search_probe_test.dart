import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/arabic_search.dart';
import 'package:quran_app/data/quran_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('probe search paths', () async {
    await QuranRepository.load();
    final qs = ['الزمر', 'الزُّمَر', 'الرحمن', 'الرَّحْمَٰن', 'قل هو الله احد', 'قل هو الله أحد', 'الحمد لله', 'الْحَمْدُ لِلَّهِ', 'يس'];
    for (final q in qs) {
      final r = QuranSearch.search(q);
      final s = QuranSearch.surahMatches(q);
      // ignore: avoid_print
      print('q="$q" verses=${r.length} firstVerse=${r.isEmpty ? "-" : r.first} surahs=${s.map((e) => "${e.n}:${e.name}").toList()}');
    }
  });
}
