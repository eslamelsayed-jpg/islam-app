import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/hisn_data.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../widgets/logo_mark.dart' show kGold;

/// Body of the «حصن المسلم» tab: the book's chapter list. Same card language as the
/// other adhkar tabs. [fs] is the reading size chosen with the slider in AzkarScreen.
class HisnTab extends StatefulWidget {
  final double fs;
  const HisnTab({super.key, required this.fs});
  @override
  State<HisnTab> createState() => _HisnTabState();
}

class _HisnTabState extends State<HisnTab> with AutomaticKeepAliveClientMixin {
  late final Future<List<HisnChapter>> _f = loadHisn();
  String _q = '';

  @override
  bool get wantKeepAlive => true;

  static String _plain(String s) => s.replaceAll(RegExp('[\u064B-\u0652\u0670\u0640]'), '');

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<List<HisnChapter>>(
      future: _f,
      builder: (_, snap) {
        if (snap.hasError) return const Center(child: Text('تعذّر تحميل حصن المسلم'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final all = snap.data!;
        final q = _plain(_q.trim());
        final list = q.isEmpty ? all : all.where((c) => _plain(c.title).contains(q)).toList();
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(14, 12, 14, 24 + MediaQuery.of(context).padding.bottom),
          itemCount: list.length + 2,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث في أبواب حصن المسلم',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: cs.surfaceContainerHighest.withOpacity(.55),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: cs.outlineVariant.withOpacity(.5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: cs.outlineVariant.withOpacity(.5)),
                    ),
                  ),
                ),
              );
            }
            if (i == list.length + 1) {
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'حصن المسلم من أذكار الكتاب والسنة\nد. سعيد بن علي بن وهف القحطاني',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.7, color: cs.onSurface.withOpacity(.6)),
                ),
              );
            }
            return _tile(list[i - 1]);
          },
        );
      },
    );
  }

  Widget _tile(HisnChapter c) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: cs.surfaceContainerHighest.withOpacity(.55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withOpacity(.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => HisnChapterScreen(chapter: c, fs: widget.fs)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.primaryContainer,
                border: Border.all(color: kGold, width: 1.4),
              ),
              child: c.number == 0
                  ? Icon(Icons.auto_stories, size: 20, color: cs.onSurface)
                  : Text(arabicNum(c.number), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  c.title,
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.9, color: cs.onSurface.withOpacity(.94)),
                ),
                Text(
                  '${arabicNum(c.adhkar.length)} ${c.adhkar.length == 1 ? 'ذكر' : 'أذكار'}',
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: kGold, fontWeight: FontWeight.w500),
                ),
              ]),
            ),
            Icon(Icons.chevron_left, color: cs.onSurface.withOpacity(.5)),
          ]),
        ),
      ),
    );
  }
}

/// One chapter: the dhikr cards, same layout as AzkarScreen._card.
class HisnChapterScreen extends StatefulWidget {
  final HisnChapter chapter;
  final double fs;
  const HisnChapterScreen({super.key, required this.chapter, required this.fs});
  @override
  State<HisnChapterScreen> createState() => _HisnChapterScreenState();
}

class _HisnChapterScreenState extends State<HisnChapterScreen> {
  late double _fs = widget.fs;
  late List<int> _left = [for (final z in widget.chapter.adhkar) z.count];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getDouble('az_fs');
      if (v != null && mounted) setState(() => _fs = v.clamp(18, 36));
    });
  }

  void _tap(int i) {
    if (_left[i] <= 0) return;
    setState(() => _left[i]--);
    _left[i] == 0 ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }

  void _reset() => setState(() => _left = [for (final z in widget.chapter.adhkar) z.count]);

  @override
  Widget build(BuildContext context) {
    final c = widget.chapter;
    final items = c.adhkar;
    final total = items.fold<int>(0, (s, z) => s + z.count);
    final done = total - _left.fold<int>(0, (s, v) => s + v);
    final allDone = _left.every((v) => v == 0);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(c.title, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 1.6)),
          centerTitle: true,
          actions: [
            if (c.hasCounters) IconButton(icon: const Icon(Icons.refresh), tooltip: 'إعادة العدّاد', onPressed: _reset),
          ],
        ),
        body: ListView.builder(
          padding: EdgeInsets.fromLTRB(14, 12, 14, 24 + MediaQuery.of(context).padding.bottom),
          itemCount: items.length + (c.hasCounters ? 1 : 0),
          itemBuilder: (_, i) {
            if (c.hasCounters && i == 0) return _progress(total == 0 ? 0 : done / total, allDone);
            final idx = c.hasCounters ? i - 1 : i;
            return _card(idx, items[idx], _left[idx], c.hasCounters);
          },
        ),
      ),
    );
  }

  Widget _progress(double v, bool allDone) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: v, minHeight: 8, color: kGold),
          ),
          if (allDone)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('تقبّل الله منك', style: TextStyle(fontFamily: 'Amiri', fontSize: 20, fontWeight: FontWeight.w700)),
            ),
        ]),
      );

  Widget _card(int i, HisnDhikr z, int remaining, bool counters) {
    final cs = Theme.of(context).colorScheme;
    final finished = counters && remaining == 0;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: finished ? .55 : 1,
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        color: cs.surfaceContainerHighest.withOpacity(.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: finished ? kGold : cs.outlineVariant.withOpacity(.5)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: counters ? () => _tap(i) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final s in z.segments) ...[
                if (s.isDhikr)
                  Text(
                    s.text,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.w400,
                      fontSize: _fs,
                      height: 2.1,
                      letterSpacing: 0,
                      color: cs.onSurface.withOpacity(.94),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      s.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.6, color: cs.onSurface.withOpacity(.7)),
                    ),
                  ),
              ],
              if (z.repeat != null) ...[
                const SizedBox(height: 6),
                Text(
                  z.repeat!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.6, color: cs.onSurface.withOpacity(.7)),
                ),
              ],
              if (z.sources.isNotEmpty || counters) const Divider(height: 24),
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // virtue first (label «الفضل»), then the citations (label «المصدر»), each part only
                    // when the book has it. The original footnote text is never rendered.
                    ..._sourceBlocks(z, cs),
                  ]),
                ),
                if (counters) ...[
                  const SizedBox(width: 12),
                  _counter(finished, remaining, z.count),
                ],
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _sourceBlocks(HisnDhikr z, ColorScheme cs) {
    final fadl = [for (final x in z.sources) if (x.fadl != null) x.fadl!];
    final refs = [for (final x in z.sources) if (x.ref != null) x.ref!];
    return [
      // the virtue/instruction reads as prose, in the same grey as the other note lines
      for (final t in fadl)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            t,
            textAlign: TextAlign.right,
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, height: 1.6, color: cs.onSurface.withOpacity(.7)),
          ),
        ),
      if (refs.isNotEmpty) ...[
        if (fadl.isNotEmpty) const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(
            'المصدر',
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, height: 1.4, color: kGold, fontWeight: FontWeight.w700),
          ),
        ),
        // one citation per line, each with a leading bullet
        for (final t in refs)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '•',
                style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.5, color: kGold, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  t,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.5, color: kGold, fontWeight: FontWeight.w500),
                ),
              ),
            ]),
          ),
      ],
    ];
  }

  Widget _counter(bool finished, int remaining, int total) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 58,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: finished ? kGold.withOpacity(.25) : cs.primaryContainer,
        border: Border.all(color: finished ? kGold : cs.primary, width: 1.6),
      ),
      child: finished
          ? Icon(Icons.check, color: cs.onSurface)
          // three-digit counts (١٠٠ in أذكار الصباح والمساء) would wrap and overflow the circle,
          // so the counter shrinks to fit instead of wrapping
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(arabicNum(remaining), maxLines: 1, softWrap: false, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.1)),
                if (total > 1)
                  Text('من ${arabicNum(total)}', maxLines: 1, softWrap: false, style: const TextStyle(fontSize: 9.5, height: 1.1)),
              ]),
            ),
    );
  }
}
