import 'package:flutter/material.dart';
import '../data/listen_data.dart';
import '../data/listen_player.dart';
import '../data/listen_store.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../widgets/logo_mark.dart' show kGold;

/// One sheikh's whole-file recordings: tap a surah to play it, download it, or
/// play it from the copy on the phone. Nothing here is synced to an ayah.
class ListenSheikhScreen extends StatefulWidget {
  final String collectionId;
  const ListenSheikhScreen({super.key, required this.collectionId});
  @override
  State<ListenSheikhScreen> createState() => _ListenSheikhScreenState();
}

class _ListenSheikhScreenState extends State<ListenSheikhScreen> {
  late final ListenCollection c = ListenLibrary.byId(widget.collectionId) ?? ListenLibrary.all.first;

  @override
  void initState() {
    super.initState();
    ListenStore.I.init();
  }

  String _fmt(Duration d) {
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${arabicNum(d.inMinutes)}:${arabicNum(int.parse(s))}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ListenPlayer.I, ListenStore.I]),
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.sheikh, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w700)),
                Text(c.title, style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: cs.onSurface.withOpacity(.7))),
              ],
            ),
          ),
          body: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: c.tracks.length + 1 + (c.partialCount > 0 ? 1 : 0),
            separatorBuilder: (_, __) => Divider(height: 1, color: cs.onSurface.withOpacity(.07)),
            itemBuilder: (ctx, i) {
              final off = c.partialCount > 0 ? 1 : 0;
              if (off == 1 && i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${arabicNum(c.completeCount)} سورة كاملة · ${arabicNum(c.partialCount)} بما تيسر',
                        style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w600, color: kGold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'السور التي لا يوجد لها تسجيل كامل عند المصدر تُعرض بما تيسر منها، بوصف المقطع كما ورد في المصدر.',
                        style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, height: 1.7, color: cs.onSurface.withOpacity(.6)),
                      ),
                    ],
                  ),
                );
              }
              final idx = i - off;
              if (idx == c.tracks.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    'المصدر: ${c.sourceLabel} — ${c.sourceUrl}',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, height: 1.6, color: cs.onSurface.withOpacity(.55)),
                  ),
                );
              }
              return _row(ctx, c.tracks[idx]);
            },
          ),
          bottomNavigationBar: _bar(context),
        );
      },
    );
  }

  Widget _row(BuildContext ctx, ListenTrack t) {
    final cs = Theme.of(ctx).colorScheme;
    final cur = ListenPlayer.I.isCurrent(c.id, t);
    final playing = cur && ListenPlayer.I.isPlaying;
    final local = ListenStore.I.has(c.id, t);
    final busy = ListenStore.I.isBusy(c.id, t);
    final prog = ListenStore.I.progress['${c.id}/${t.id}'];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconButton(
        icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: kGold, size: 30),
        onPressed: () => ListenPlayer.I.toggle(c.id, t, local: ListenStore.I.fileFor(c.id, t)),
      ),
      title: Text(t.title, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15)),
      subtitle: t.note.isEmpty
          ? null
          : Text(t.note, style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: cs.onSurface.withOpacity(.65))),
      trailing: busy
          ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(value: prog, strokeWidth: 2))
          : IconButton(
              icon: Icon(local ? Icons.offline_pin : Icons.download_outlined,
                  color: local ? kGold : cs.onSurface.withOpacity(.6)),
              tooltip: local ? 'محفوظ للاستماع دون إنترنت' : 'تحميل',
              onPressed: () async {
                if (local) {
                  await ListenStore.I.delete(c.id, t);
                } else {
                  final ok = await ListenStore.I.download(c.id, t);
                  if (!ok && ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('تعذّر تحميل هذا الملف الآن')),
                    );
                  }
                }
              },
            ),
      onTap: () => ListenPlayer.I.toggle(c.id, t, local: ListenStore.I.fileFor(c.id, t)),
    );
  }

  Widget? _bar(BuildContext context) {
    final p = ListenPlayer.I;
    final t = p.track;
    if (t == null || p.collectionId != c.id) return null;
    final cs = Theme.of(context).colorScheme;
    final dur = p.duration;
    final pos = p.position;
    final max = dur.inMilliseconds.toDouble();
    final val = pos.inMilliseconds.toDouble().clamp(0.0, max <= 0 ? 0.0 : max);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(.55),
        border: Border(top: BorderSide(color: kGold.withOpacity(.3))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            IconButton(
              icon: Icon(p.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, color: kGold, size: 34),
              onPressed: () => p.toggle(c.id, t, local: ListenStore.I.fileFor(c.id, t)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w600)),
                  Text(
                    p.failed ? 'تعذّر تشغيل هذا الملف الآن' : '${_fmt(pos)} / ${_fmt(dur)}',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: p.failed ? cs.error : cs.onSurface.withOpacity(.65)),
                  ),
                ],
              ),
            ),
            IconButton(icon: const Icon(Icons.close), onPressed: () => p.stop()),
          ]),
          Slider(
            value: val,
            max: max <= 0 ? 1 : max,
            onChanged: max <= 0 ? null : (v) => p.seek(Duration(milliseconds: v.round())),
          ),
        ],
      ),
    );
  }
}
