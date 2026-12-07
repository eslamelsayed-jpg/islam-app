import 'package:flutter/material.dart';
import '../main.dart' show listenAudio, listenInitError;
import '../data/listen_data.dart';
import '../data/listen_store.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../widgets/logo_mark.dart' show kGold;
import 'listen_sheikh_screen.dart';

/// «للاستماع فقط»: the sheikhs whose recitations are kept as whole files and
/// played as ordinary audio. No ayah sync anywhere in this section.
class ListenScreen extends StatefulWidget {
  const ListenScreen({super.key});
  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  @override
  void initState() {
    super.initState();
    ListenStore.I.init();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('للاستماع فقط')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'تسجيلات كاملة تُشغَّل كما هي، بلا تزامن مع الآيات، ويمكن تحميل كل تسجيل للاستماع دون إنترنت.',
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.7, color: cs.onSurface.withOpacity(.7)),
          ),
          if (listenAudio == null) _serviceNotice(context),
          const SizedBox(height: 12),
          for (final c in ListenLibrary.all) _card(context, c),
        ],
      ),
    );
  }

  /// Shown only when the platform refused the background audio service: the
  /// recordings cannot play then, and the reason is printed instead of leaving
  /// every row looking like a button that does nothing.
  Widget _serviceNotice(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.errorContainer.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'التشغيل في الخلفية غير متاح على هذا الجهاز، ولن تعمل التلاوات هنا.',
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w700, color: cs.onErrorContainer),
        ),
        if (listenInitError != null) ...[
          const SizedBox(height: 4),
          SelectableText(
            listenInitError!,
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: cs.onErrorContainer.withValues(alpha: .8)),
          ),
        ],
      ]),
    );
  }

  Widget _card(BuildContext context, ListenCollection c) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerHighest.withOpacity(.35),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: kGold.withOpacity(.35)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        leading: CircleAvatar(
          backgroundColor: kGold.withOpacity(.15),
          child: const Icon(Icons.headphones, color: kGold, size: 20),
        ),
        title: Text(c.sheikh, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w700)),
        subtitle: Text(
          '${c.title} · ${arabicNum(c.tracks.length)} ${c.clips ? 'تلاوة' : 'سورة'}',
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: cs.onSurface.withOpacity(.7)),
        ),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ListenSheikhScreen(collectionId: c.id)),
        ),
      ),
    );
  }
}
