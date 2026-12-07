import 'package:flutter/material.dart';
import '../data/listen_data.dart';
import '../data/listen_player.dart';
import '../data/listen_store.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../widgets/listen_bar.dart';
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
            itemCount: c.tracks.length + 2,
            separatorBuilder: (_, __) => Divider(height: 1, color: cs.onSurface.withOpacity(.07)),
            itemBuilder: (ctx, i) {
              const off = 1;
              if (off == 1 && i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.clips
                            ? '${arabicNum(c.tracks.length)} تلاوة'
                            : c.partialCount > 0
                                ? '${arabicNum(c.completeCount)} سورة كاملة · ${arabicNum(c.partialCount)} بما تيسر'
                                : '${arabicNum(c.tracks.length)} سورة',
                        style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w600, color: kGold),
                      ),
                      if (c.clips || c.partialCount > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          c.clips
                              ? 'كل سطر يحمل عنوانه كما نشره المصدر، وليس كل تسجيل سورة كاملة.'
                              : 'السور التي لا يوجد لها تسجيل كامل عند المصدر تُعرض بما تيسر منها، بوصف المقطع كما ورد في المصدر.',
                          style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, height: 1.7, color: cs.onSurface.withOpacity(.6)),
                        ),
                      ],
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
    return ListenBar(
      title: t.title,
      position: p.position,
      duration: p.duration,
      playing: p.isPlaying,
      failed: p.failed,
      endMode: p.endMode,
      hasNext: p.hasNext,
      hasPrevious: p.hasPrevious,
      onPlayPause: () => p.toggle(c.id, t, local: ListenStore.I.fileFor(c.id, t)),
      onNext: p.next,
      onPrevious: p.previous,
      onCycleEndMode: p.cycleEndMode,
      onSeek: (d) => p.seek(d),
      onClose: () => p.stop(),
    );
  }
}
