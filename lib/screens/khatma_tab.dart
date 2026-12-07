import 'package:flutter/material.dart';
import '../data/khatma_state.dart';
import '../data/quran_repository.dart';
import '../data/reader_session.dart';
import '../widgets/logo_mark.dart' show kGold;
import 'khatma_dua_tab.dart';
import 'reader_screen.dart';

/// Opens the Mushaf in KHATMA mode: a separate reader route on the root navigator with its own
/// session, so its position, read-pages and history never mix with the Surah tab.
void openKhatmaReader(BuildContext c, int page) => Navigator.of(c, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => ReaderScreen(page: page, session: const KhatmaSession())),
    );

class KhatmaTab extends StatelessWidget {
  const KhatmaTab({super.key});

  static String _date(DateTime d) => '${arabicNum(d.day)}/${arabicNum(d.month)}/${arabicNum(d.year)}';

  Future<void> _confirmReset(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('بدء ختمة جديدة؟'),
          content: const Text('سيُصفَّر تقدّم الختمة الحالية (الصفحات المقروءة). لا يتأثر موضع القراءة في تبويب السور ولا الفواصل.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابدأ من جديد')),
          ],
        ),
      ),
    );
    if (yes == true) khatmaState.resetKhatma();
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Column(children: [
          // the section's own two tabs: the khatmah itself, and the du'a of completing it
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: TabBar(
              labelStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 14.5, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 14.5),
              tabs: const [Tab(text: 'الختمة'), Tab(text: 'دعاء ختم القرآن')],
            ),
          ),
          Expanded(
            child: TabBarView(children: [
              _body(context),
              const KhatmaDuaTab(),
            ]),
          ),
        ]),
      );

  Widget _body(BuildContext context) => ListenableBuilder(
        listenable: khatmaState,
        builder: (ctx, _) {
          final k = khatmaState;
          final cs = Theme.of(ctx).colorScheme;
          final done = k.completed;
          // PageStorageKey keeps the section's scroll position when switching to the du'a tab
          return ListView(key: const PageStorageKey('khatma_body'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [

            // ── مدة الختمة والصفحات في اليوم: أول حاجة في التاب، ومؤثرة فورًا ──
            Card(
              elevation: 0,
              color: cs.surfaceContainerHighest.withOpacity(.35),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('مدة الختمة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final d in [7, 15, 30, 60, 90])
                      ChoiceChip(
                        label: Text('${arabicNum(d)} يوم'),
                        selected: k.customPerDay == null && k.days == d,
                        onSelected: (_) => k.setDays(d),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.edit_calendar, size: 18),
                      label: Text(k.customPerDay != null ? '${arabicNum(k.days)} يوم' : 'أيام مخصصة'),
                      onPressed: () async {
                        final ctl = TextEditingController(text: '${k.days}');
                        final v = await showDialog<int>(
                          context: ctx,
                          builder: (dctx) => AlertDialog(
                            title: const Text('عدد أيام الختمة'),
                            content: TextField(
                              controller: ctl,
                              keyboardType: TextInputType.number,
                              autofocus: true,
                              decoration: const InputDecoration(
                                labelText: 'أي عدد أيام من ١ إلى ١٢٠٠',
                                helperText: 'الصفحات في اليوم = ٦٠٤ ÷ الأيام، مقرّبة لأعلى',
                              ),
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('إلغاء')),
                              FilledButton(
                                onPressed: () {
                                  final n = int.tryParse(ctl.text.trim());
                                  Navigator.pop(dctx, (n == null || n < 1 || n > 1200) ? null : n);
                                },
                                child: const Text('حفظ'),
                              ),
                            ],
                          ),
                        );
                        if (v != null) k.setDays(v);
                      },
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    const Text('صفحات في اليوم', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('perday-${k.perDay}'),
                        initialValue: '${k.perDay}',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                          helperText: 'اتكتبها بنفسك',
                          helperMaxLines: 2,
                        ),
                        onFieldSubmitted: (v) {
                          final n = int.tryParse(v.trim());
                          if (n != null) k.setPagesPerDay(n);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () => k.setPagesPerDay(k.perDay),
                      child: const Text('تطبيق'),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    '${arabicNum(k.days)} يوم · ${arabicNum(k.perDay)} صفحة في اليوم · الختم المتوقع ${arabicNum(k.expectedFinish.day)}/${arabicNum(k.expectedFinish.month)}',
                    style: TextStyle(fontSize: 13, color: cs.onSurface.withOpacity(.8)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),

            // ── overall progress ring ──
            Card(
              elevation: 0,
              color: cs.surfaceContainerHighest.withOpacity(.5),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  SizedBox(
                    width: 104,
                    height: 104,
                    child: Stack(alignment: Alignment.center, children: [
                      SizedBox(
                        width: 104,
                        height: 104,
                        child: CircularProgressIndicator(value: k.progress, strokeWidth: 9, color: kGold, backgroundColor: cs.outlineVariant.withOpacity(.4)),
                      ),
                      Text('${arabicNum((k.progress * 100).floor())}٪', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${arabicNum(k.readCount)} من ${arabicNum(QuranRepository.pageCount)} صفحة', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text(done ? 'أتممتَ الختمة، تقبّل الله منك' : 'باقٍ ${arabicNum(QuranRepository.pageCount - k.readCount)} صفحة'),
                      if (!done) ...[
                        const SizedBox(height: 4),
                        Text('الختم المتوقع: ${_date(k.expectedFinish)}', style: TextStyle(fontSize: 12, color: cs.onSurface.withOpacity(.65))),
                      ],
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),

            // ── today's wird ──
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: kGold.withOpacity(.6))),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Icon(Icons.today, color: kGold),
                    const SizedBox(width: 8),
                    const Text('ورد اليوم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Text('${arabicNum(k.wirdDone)} / ${arabicNum(k.wirdPages)} صفحة'),
                  ]),
                  const SizedBox(height: 6),
                  if (!done) Text('من صفحة ${arabicNum(k.wirdFrom)} إلى صفحة ${arabicNum(k.wirdTo)}', style: TextStyle(color: cs.onSurface.withOpacity(.7))),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: k.wirdPages == 0 ? 0 : k.wirdDone / k.wirdPages,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                    color: kGold,
                  ),
                  const SizedBox(height: 14),
                  if (done)
                    const Text('ما شاء الله، أتممتَ الختمة', textAlign: TextAlign.center)
                  else if (k.wirdComplete) ...[
                    const Text('أتممتَ ورد اليوم ✓', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => openKhatmaReader(ctx, k.firstUnread.clamp(1, 604)),
                      icon: const Icon(Icons.menu_book),
                      label: const Text('متابعة القراءة زيادة'),
                    ),
                  ] else
                    FilledButton.icon(
                      onPressed: () => openKhatmaReader(ctx, k.wirdResumePage),
                      icon: const Icon(Icons.menu_book),
                      label: Text(k.wirdDone == 0 ? 'ابدأ الورد' : 'تابع الورد'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 12),

            // ── stats ──
            Row(children: [
              Expanded(child: _Stat(icon: Icons.local_fire_department, color: Colors.orange, value: arabicNum(k.streak), label: 'يوم متتالي')),
              const SizedBox(width: 10),
              Expanded(child: _Stat(icon: Icons.auto_stories, color: cs.primary, value: arabicNum(k.todayCount), label: 'صفحة اليوم')),
              const SizedBox(width: 10),
              Expanded(child: _Stat(icon: Icons.speed, color: kGold, value: arabicNum(k.perDay), label: 'صفحة / يوم')),
            ]),
            const SizedBox(height: 8),

            ListTile(
              leading: const Icon(Icons.play_circle_outline),
              title: const Text('متابعة الختمة'),
              subtitle: Text('صفحة ${arabicNum(k.resumePage)}'),
              onTap: () => openKhatmaReader(ctx, k.resumePage),
            ),

            // ── per-juz progress ──
            ExpansionTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('تقدّم الأجزاء'),
              children: [
                for (final (i, e) in k.juzProgress().indexed)
                  ListTile(
                    dense: true,
                    title: Row(children: [
                      SizedBox(width: 74, child: Text('الجزء ${arabicNum(i + 1)}')),
                      Expanded(child: LinearProgressIndicator(value: e.$1 / e.$2, minHeight: 6, borderRadius: BorderRadius.circular(6), color: kGold)),
                      const SizedBox(width: 10),
                      Text('${arabicNum(e.$1)}/${arabicNum(e.$2)}', style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
              ],
            ),

            const SizedBox(height: 14),
            // ── سجل القراءة: الوقت الفعلي على المصحف، محفوظ على الجهاز فقط ──
            Card(
              elevation: 0,
              color: cs.surfaceContainerHighest.withOpacity(.35),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Icon(Icons.local_fire_department, color: kGold, size: 20),
                    const SizedBox(width: 8),
                    Text('سجل القراءة', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Text('${arabicNum(k.streak)} يوم متتابع',
                        style: TextStyle(fontSize: 13, color: cs.onSurface.withOpacity(.75))),
                  ]),
                  const SizedBox(height: 10),
                  for (final (label, mins) in k.recentDays(7))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        SizedBox(width: 92, child: Text(label, style: const TextStyle(fontSize: 13.5))),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: k.recentDays(7).map((e) => e.$2).fold<int>(1, (a, b) => a > b ? a : b) == 0
                                  ? 0
                                  : mins / k.recentDays(7).map((e) => e.$2).fold<int>(1, (a, b) => a > b ? a : b),
                              minHeight: 6,
                              color: kGold,
                              backgroundColor: cs.onSurface.withOpacity(.08),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 62,
                          child: Text(mins == 0 ? '—' : '${arabicNum(mins)} دقيقة',
                              textAlign: TextAlign.left,
                              style: TextStyle(fontSize: 12.5, color: cs.onSurface.withOpacity(.8))),
                        ),
                      ]),
                    ),
                  const Divider(height: 18),
                  Text(
                    'آخر جلسة: ${k.sessionAt.isEmpty ? '—' : k.sessionAt} · ${arabicNum(k.lastSessionMinutes)} دقيقة',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurface.withOpacity(.72)),
                  ),
                  const SizedBox(height: 4),
                  Text('المتوسط اليومي: ${arabicNum(k.avgMinutes)} دقيقة',
                      style: TextStyle(fontSize: 12.5, color: cs.onSurface.withOpacity(.72))),
                ]),
              ),
            ),

            TextButton.icon(onPressed: () => _confirmReset(ctx), icon: const Icon(Icons.restart_alt), label: const Text('بدء ختمة جديدة')),
            Text(
              'تُحتسب الصفحة كمقروءة عند الضغط على «تم القراءة» داخل قارئ الختمة. التصفّح من تبويب السور لا يغيّر الختمة.',
              style: TextStyle(fontSize: 12, color: cs.onSurface.withOpacity(.6)),
            ),
          ]);
        },
      );
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  const _Stat({required this.icon, required this.color, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(.5),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(fontSize: 11)),
          ]),
        ),
      );
}
