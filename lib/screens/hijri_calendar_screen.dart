import 'package:flutter/material.dart';
import '../data/hijri.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../widgets/logo_mark.dart' show kGold;

/// Hijri calendar (Umm al-Qura). Everything is computed from a bundled month
/// table, so the screen works with no network; the online check is optional and
/// only compares, it never replaces the local result.
class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key});
  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  late HijriDate _today = HijriDate.today();
  late HijriDate _month = HijriDate(_today.y, _today.m, 1);
  HijriDate? _selected;
  String? _onlineNote;
  bool _checking = false;

  static const _week = ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];

  Future<void> _checkOnline() async {
    setState(() {
      _checking = true;
      _onlineNote = null;
    });
    final h = await onlineHijriToday();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _onlineNote = h == null
          ? 'لا يوجد اتصال. التقويم المحلي يعمل كما هو.'
          : (h == _today
              ? 'تقويم الإنترنت يوافق التقويم المحلي اليوم.'
              : 'تقويم الإنترنت يعطي ${h.d} ${h.monthName} ${h.y} — فرق يوم واحد عن المحلي.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final len = _month.length;
    final offset = HijriDate(_month.y, _month.m, 1).weekdayIndex;
    final cells = <Widget>[
      for (var i = 0; i < offset; i++) const SizedBox(),
      for (var d = 1; d <= len; d++) _dayCell(HijriDate(_month.y, _month.m, d), cs),
    ];
    final occ = <HijriDate>[
      for (var d = 1; d <= len; d++)
        if (occasionOf(HijriDate(_month.y, _month.m, d)) != null) HijriDate(_month.y, _month.m, d),
    ];
    final first = HijriDate(_month.y, _month.m, 1).gregorian;
    final last = HijriDate(_month.y, _month.m, len).gregorian;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('التقويم الهجري'),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // today
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kGold.withOpacity(.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kGold.withOpacity(.55)),
              ),
              child: Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kGold, width: 1.6)),
                  child: Text(arabicNum(_today.d), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kGold)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('اليوم · ${_today.weekdayName}',
                        style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text('${arabicNum(_today.d)} ${_today.monthName} ${arabicNum(_today.y)} هـ',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(_gregLabel(_today), style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 18),

            // month navigator
            Row(children: [
              IconButton(
                tooltip: 'الشهر السابق',
                onPressed: () => setState(() {
                  _month = _month.addMonths(-1);
                  _selected = null;
                }),
                icon: const Icon(Icons.chevron_right),
              ),
              Expanded(
                child: Column(children: [
                  Text('${_month.monthName} ${arabicNum(_month.y)} هـ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text('${arabicNum(first.day)} ${_monthsEn[first.month - 1]} — ${arabicNum(last.day)} ${_monthsEn[last.month - 1]} ${arabicNum(last.year)} م',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ),
              IconButton(
                tooltip: 'الشهر التالي',
                onPressed: () => setState(() {
                  _month = _month.addMonths(1);
                  _selected = null;
                }),
                icon: const Icon(Icons.chevron_left),
              ),
            ]),
            const SizedBox(height: 6),

            // weekday header
            Row(
              children: [
                for (final w in _week)
                  Expanded(
                    child: Center(
                      child: Text(w, style: TextStyle(fontSize: 12, color: cs.onSurface.withOpacity(.6))),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Divider(height: 1, color: cs.outlineVariant.withOpacity(.5)),
            const SizedBox(height: 6),

            // grid
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.15,
              children: cells,
            ),

            if (_selected != null) ...[
              const SizedBox(height: 6),
              _detail(_selected!, cs),
            ],

            if (occ.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text('مناسبات الشهر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              for (final h in occ)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline, color: kGold, size: 20),
                  title: Text(occasionOf(h)!),
                  subtitle: Text('${arabicNum(h.d)} ${h.monthName} · ${h.weekdayName} · ${_g(h.gregorian)}'),
                  onTap: () => setState(() => _selected = h),
                ),
            ],

            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant.withOpacity(.6)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('تقويم أم القرى', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('محسوب من جدول أم القرى الرسمي (١٤٠٠–١٥٠٠هـ) المحفوظ داخل التطبيق، ويعمل دون إنترنت.',
                    style: TextStyle(fontSize: 12.5, height: 1.6, color: cs.onSurface.withOpacity(.75))),
                const SizedBox(height: 4),
                Text('قد يختلف يومًا واحدًا عن رؤية الهلال المحلية في بعض الأشهر.',
                    style: TextStyle(fontSize: 12.5, height: 1.6, color: cs.onSurface.withOpacity(.75))),
                const SizedBox(height: 8),
                Row(children: [
                  TextButton.icon(
                    onPressed: _checking ? null : _checkOnline,
                    icon: _checking
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.wifi_tethering, size: 18),
                    label: const Text('تحقق من تقويم الإنترنت'),
                  ),
                ]),
                if (_onlineNote != null)
                  Text(_onlineNote!, style: const TextStyle(fontSize: 12.5, color: kGold)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCell(HijriDate h, ColorScheme cs) {
    final isToday = h == _today;
    final isSel = h == _selected;
    final hasOcc = occasionOf(h) != null;
    final fg = isSel
        ? (Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white)
        : cs.onSurface;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _selected = h),
        child: Container(
          decoration: BoxDecoration(
            color: isSel ? kGold : (isToday ? kGold.withOpacity(.16) : null),
            borderRadius: BorderRadius.circular(10),
            border: isToday && !isSel ? Border.all(color: kGold, width: 1.2) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(arabicNum(h.d), style: TextStyle(fontSize: 15, color: fg, fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
              const SizedBox(height: 2),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasOcc ? (isSel ? fg : kGold) : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(HijriDate h, ColorScheme cs) {
    final occ = occasionOf(h);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceVariant.withOpacity(.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        const Icon(Icons.event, color: kGold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${h.weekdayName} ${arabicNum(h.d)} ${h.monthName} ${arabicNum(h.y)} هـ',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 3),
            Text(_gregLabel(h), style: TextStyle(fontSize: 12.5, color: cs.onSurface.withOpacity(.7))),
            if (occ != null) ...[
              const SizedBox(height: 3),
              Text(occ, style: const TextStyle(fontSize: 12.5, color: kGold)),
            ],
          ]),
        ),
      ]),
    );
  }

  static const _monthsEn = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  String _g(DateTime d) => '${arabicNum(d.day)} ${_monthsEn[d.month - 1]} ${arabicNum(d.year)}';
  String _gregLabel(HijriDate h) {
    final g = h.gregorian;
    return '${arabicNum(g.day)} ${_monthsEn[g.month - 1]} ${arabicNum(g.year)} م';
  }
}
