import 'package:flutter/material.dart';
import '../data/arabic_search.dart';
import '../data/quran_repository.dart';
import 'home_screen.dart';

/// The app's green, used for the surah number badge in search results.
const Color kSearchBadge = Color(0xFF00513A);

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctl = TextEditingController();
  List<int> _res = [];
  List<Surah> _sur = [];
  List<String> _tokens = [];

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _run(String q) {
    setState(() {
      _tokens = searchTokens(q);
      _res = QuranSearch.search(q);
      _sur = QuranSearch.surahMatches(q);
    });
  }

  List<TextSpan> _highlight(String text, Color bg) {
    final words = text.split(' ');
    final spans = <TextSpan>[];
    for (var i = 0; i < words.length; i++) {
      final n = normalizeAr(words[i]);
      final hit = _tokens.any((t) => n.contains(t));
      spans.add(TextSpan(
        text: i < words.length - 1 ? '${words[i]} ' : words[i],
        style: hit ? TextStyle(backgroundColor: bg, fontWeight: FontWeight.bold) : null,
      ));
    }
    return spans;
  }

  Widget _content(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final empty = _tokens.isEmpty;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: TextField(
          controller: _ctl,
          onChanged: _run,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'ابحث في القرآن: كلمة، عبارة، أو اسم سورة',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _ctl.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _ctl.clear();
                      _run('');
                    }),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide(color: cs.onSurface.withOpacity(.22)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide(color: cs.primary, width: 1.6),
            ),
          ),
        ),
      ),
      Expanded(
        child: empty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('اكتب كلمة أو أكثر للبحث في القرآن الكريم\nيعمل البحث دون اعتبار للتشكيل',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                ),
              )
            : (_res.isEmpty && _sur.isEmpty)
                ? const Center(child: Text('لا توجد نتائج'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: 1 + _sur.length + _res.length,
                    itemBuilder: (ctx, i) {
                      if (i == 0) {
                        final more = _res.length >= 200 ? '+' : '';
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                          child: Text('${arabicNum(_res.length)}$more آية',
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: 12.5, color: cs.onSurface.withOpacity(.55))),
                        );
                      }
                      if (i <= _sur.length) return _surahCard(ctx, _sur[i - 1]);
                      final g = _res[i - 1 - _sur.length];
                      final (s, a) = QuranRepository.byGlobal(g);
                      final page = QuranRepository.ayahPage[g]!;
                      return ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                        title: RichText(
                          textDirection: TextDirection.rtl,
                          text: TextSpan(
                            style: TextStyle(fontFamily: 'AmiriQuran', fontSize: 21, height: 2, color: cs.onSurface),
                            children: _highlight(a.text, cs.primary.withOpacity(.25)),
                          ),
                        ),
                        subtitle: Text('${s.name} · آية ${arabicNum(a.i)} · صفحة ${arabicNum(page)}',
                            style: TextStyle(fontSize: 12, color: cs.onSurface.withOpacity(.6))),
                        onTap: () => openPage(ctx, page, focusG: g),
                      );
                    },
                  ),
      ),
    ]);
  }

  /// Self-contained on purpose: this screen is shown as a tab inside the home
  /// Scaffold, and also pushed straight onto the root navigator from the mushaf
  /// toolbar, where there is no Scaffold, no app background and no RTL above it.
  /// It therefore carries its own Scaffold, background and Directionality, and
  /// shows a back arrow only when it was pushed as a route.
  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: canPop ? AppBar(title: const Text('البحث'), centerTitle: true) : null,
        body: SafeArea(child: _content(context)),
      ),
    );
  }

  /// One surah result: number in a green disc, the name, then the ayah count.
  Widget _surahCard(BuildContext ctx, Surah s) {
    final cs = Theme.of(ctx).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      leading: Container(
        width: 33,
        height: 33,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: kSearchBadge, shape: BoxShape.circle),
        child: Text(
          arabicNum(s.n),
          style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
      title: Text(
        s.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w700, fontSize: 20.5, height: 1.5),
      ),
      subtitle: Text('${arabicNum(s.ayahs.length)} آية',
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: cs.onSurface.withOpacity(.6))),
      onTap: () => openPage(ctx, QuranRepository.ayahPage[s.ayahs.first.g]!),
    );
  }
}
