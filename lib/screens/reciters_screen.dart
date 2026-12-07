import 'package:flutter/material.dart';
import '../data/arabic_search.dart';
import '../data/audio_store.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../data/reciters.dart';
import '../main.dart';
import 'downloads_screen.dart';

/// Reciters grouped by sheikh, one row per edition (مرتّل / مجوّد / معلّم / تراويح).
///
/// Every edition in the catalogue is always listed. The availability check only labels a row:
/// a source that cannot be reached is shown as such and stays tappable, so a failed check can
/// never empty the screen and a bad moment on the network never loses a reciter.
class RecitersScreen extends StatefulWidget {
  const RecitersScreen({super.key});
  @override
  State<RecitersScreen> createState() => _RecitersScreenState();
}

class _RecitersScreenState extends State<RecitersScreen> {
  String _q = '';
  int _done = 0, _total = 0;
  bool _checking = false;
  String? _busy;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify({bool force = false}) async {
    setState(() {
      _checking = true;
      _total = Reciters.all.length;
      _done = Reciters.attempted.length;
    });
    await Reciters.verifyAll(
      force: force,
      onProgress: (d, t) {
        if (mounted) setState(() { _done = d; _total = t; });
      },
    );
    if (mounted) setState(() => _checking = false);
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
  }

  Future<void> _pick(Reciter r) async {
    setState(() => _busy = r.id);
    var ok = Reciters.checked[r.id] == true;
    if (!ok) {
      ProbeResult st;
      try {
        st = await AudioStore.I.probeState(r);
      } catch (_) {
        st = ProbeResult.unknown;
      }
      Reciters.attempted.add(r.id);
      if (st == ProbeResult.ok) {
        Reciters.checked[r.id] = true;
        ok = true;
      } else if (st == ProbeResult.dead) {
        Reciters.checked[r.id] = false;
      } else {
        Reciters.checked.remove(r.id);
      }
    }
    if (!mounted) return;
    setState(() => _busy = null);
    if (ok) {
      appState.setReciter(r.id, r.displayName);
      _toast('تم اختيار ${r.displayName}');
    } else if (Reciters.checked[r.id] == false) {
      _toast('هذه النسخة غير متاحة حالياً عند المصدر');
    } else {
      _toast('تعذّر الوصول إلى المصدر الآن · تحقق من الاتصال ثم أعد المحاولة');
    }
  }

  String _source(Reciter r) {
    if (AudioStore.I.anyFor(r.id)) return 'يوجد صوت محمّل';
    final st = Reciters.checked[r.id];
    if (st == true) return 'متاح · بثّ وتحميل';
    if (st == false) return 'المصدر غير متاح الآن · اضغط للمحاولة';
    if (Reciters.attempted.contains(r.id)) return 'لم يُتحقق من المصدر · اضغط للتشغيل';
    return 'جارٍ التحقق…';
  }

  @override
  Widget build(BuildContext context) {
    final nq = normalizeAr(_q);
    final groups = <String, List<Reciter>>{};
    for (final r in Reciters.all) {
      if (nq.isNotEmpty && !normalizeAr('${r.groupName} ${r.name}').contains(nq)) continue;
      groups.putIfAbsent(r.groupName, () => []).add(r);
    }
    final dead = Reciters.deadCount;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('القرّاء'),
          centerTitle: true,
          actions: [
            IconButton(icon: const Icon(Icons.refresh), tooltip: 'إعادة التحقق من المصادر', onPressed: _checking ? null : () => _verify(force: true)),
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن قارئ',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          if (_checking) ...[
            LinearProgressIndicator(value: _total == 0 ? null : _done / _total),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Text('جارٍ التحقق من مصادر الصوت… ${arabicNum(_done)} / ${arabicNum(_total)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            ),
          ] else if (dead > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Text(
                'مصدر ${arabicNum(dead)} نسخة غير متاح الآن · كل النسخ معروضة، واضغط أي نسخة لإعادة المحاولة',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          Expanded(
            child: ListenableBuilder(
              listenable: appState,
              builder: (ctx, __) => groups.isEmpty
                  ? const Center(child: Text('لا توجد نتائج'))
                  : ListView(children: [
                      for (final e in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                          child: Text(e.key, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(ctx).colorScheme.primary)),
                        ),
                        for (final r in e.value) _tile(ctx, r),
                      ],
                    ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _tile(BuildContext ctx, Reciter r) {
    final sel = Reciters.byId(appState.reciter).id == r.id;
    final cs = Theme.of(ctx).colorScheme;
    final dead = Reciters.checked[r.id] == false;
    return ListTile(
      leading: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: sel ? cs.primary : (dead ? cs.onSurface.withOpacity(.35) : null)),
      title: Text(
        r.style == ReciterStyle.other ? r.name : r.style.label,
        style: dead ? TextStyle(color: cs.onSurface.withOpacity(.55)) : null,
      ),
      subtitle: Text(_source(r)),
      trailing: _busy == r.id
          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : IconButton(
              icon: const Icon(Icons.cloud_download_outlined),
              tooltip: 'التحميل الصوتي',
              onPressed: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => DownloadsScreen(reciter: r))),
            ),
      onTap: () => _pick(r),
    );
  }
}
