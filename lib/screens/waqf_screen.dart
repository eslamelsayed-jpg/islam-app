import 'package:flutter/material.dart';
import '../widgets/logo_mark.dart';

/// One sign: its symbol as printed in the mushaf, what it means, an example, and the
/// published source the meaning is taken from.
class WaqfMark {
  final String symbol; // how the sign is written in the mushaf
  final String name; // its name in Arabic
  final String meaning; // what it tells the reader
  final String source; // where this meaning is published
  final String? example; // an ayah where it appears
  final bool disputed; // sources disagree: shown as a disagreement, never settled here
  const WaqfMark({
    required this.symbol,
    required this.name,
    required this.meaning,
    required this.source,
    this.example,
    this.disputed = false,
  });
}

/// Meanings are quoted from published sources, one line per sign. Nothing here is the
/// app's own wording: where the two published sources disagree the card says so instead
/// of picking one, and the reader is sent back to his own mushaf and his teacher.
const _kSources = {
  'quranvalues':
      'قيم القرآن — «علامات الوقف في القرآن: معناها وأمثلتها من مصحف المدينة»، نقلاً عن مصحف المدينة النبوية (مجمع الملك فهد)',
  'zayenha':
      'زينها قرآن — «علامات الوقف في المصحف»، نقلاً عن «منار الهدى في بيان الوقف والابتداء» للأشموني ومصحف مجمع الملك فهد',
  'dabt': 'علامات الضبط في مصحف المدينة — Online Quran (جمع السيد عبد السلام، مراجعة د. عظمى والسيد سراج منير)',
};

const _kWaqfAgreed = <WaqfMark>[
  WaqfMark(
    symbol: 'مـ',
    name: 'الوقف اللازم',
    meaning: 'يلزم الوقف هنا؛ لأن وصل الكلام بما بعده يوهم معنى غير مراد.',
    example: '﴿إِنَّمَا يَسْتَجِيبُ الَّذِينَ يَسْمَعُونَ مـ وَالْمَوْتَىٰ يَبْعَثُهُمُ اللَّهُ﴾ — الأنعام ٣٦',
    source: 'قيم القرآن (مصحف المدينة) · زينها قرآن',
  ),
  WaqfMark(
    symbol: 'ج',
    name: 'الوقف الجائز جوازًا مستوي الطرفين',
    meaning: 'يجوز الوقف ويجوز الوصل، ولا يترجح أحدهما على الآخر.',
    example: '﴿نَّحْنُ نَقُصُّ عَلَيْكَ نَبَأَهُم بِالْحَقِّ ج إِنَّهُمْ فِتْيَةٌ آمَنُوا بِرَبِّهِمْ﴾ — الكهف ١٣',
    source: 'قيم القرآن (مصحف المدينة) · زينها قرآن',
  ),
  WaqfMark(
    symbol: '∴ ∴',
    name: 'تعانق الوقف',
    meaning: 'تُوضع في موضعين متقاربين: إذا وقفت على أحدهما لم تقف على الآخر، ولا وقف عليهما معًا.',
    example: '﴿ذَٰلِكَ الْكِتَابُ لَا رَيْبَ ∴ فِيهِ ∴ هُدًى لِّلْمُتَّقِينَ﴾ — البقرة ٢',
    source: 'قيم القرآن (مصحف المدينة)',
  ),
  WaqfMark(
    symbol: 'لا',
    name: 'الوقف الممنوع',
    meaning: 'لا تقف هنا، والوصل واجب.',
    source: 'زينها قرآن (نقلاً عن منار الهدى ومصحف مجمع الملك فهد)',
  ),
  WaqfMark(
    symbol: 'ز',
    name: 'الوقف المجوّز',
    meaning: 'الوقف مسموح، والوصل أولى.',
    source: 'زينها قرآن (نقلاً عن منار الهدى ومصحف مجمع الملك فهد)',
  ),
  WaqfMark(
    symbol: 'ص',
    name: 'الوقف المرخَّص',
    meaning: 'لا يقف عنده إلا لضرورة كضيق النَّفَس، والوصل أفضل.',
    source: 'زينها قرآن (نقلاً عن منار الهدى ومصحف مجمع الملك فهد)',
  ),
];

/// Sources disagree on these two, so the card shows both readings side by side and says
/// plainly that it is not settled here.
const _kWaqfDisputed = <WaqfMark>[
  WaqfMark(
    symbol: 'صلى',
    name: 'موضع مختلف عليه بين المصدرين',
    meaning: 'قيم القرآن: الوقف جائز والوصل أولى.\n'
        'زينها قرآن: الوصل لازم، لا تقف عنده.\n'
        'المصدران مختلفان، ولم يُرجَّح أحدهما هنا — راجع مصحفك وشيخك.',
    example: '﴿وَإِن يَمْسَسْكَ اللَّهُ بِضُرٍّ فَلَا كَاشِفَ لَهُ إِلَّا هُوَ صلى وَإِن يَمْسَسْكَ بِخَيْرٍ﴾ — الأنعام ١٧',
    source: 'قيم القرآن · زينها قرآن (اختلاف)',
    disputed: true,
  ),
  WaqfMark(
    symbol: 'قلى',
    name: 'موضع مختلف عليه بين المصدرين',
    meaning: 'قيم القرآن: الوقف جائز والوقف أولى.\n'
        'زينها قرآن: الوقف جائز والوصل أولى.\n'
        'المصدران مختلفان، ولم يُرجَّح أحدهما هنا — راجع مصحفك وشيخك.',
    example: '﴿قُل رَّبِّي أَعْلَمُ بِعِدَّتِهِم مَّا يَعْلَمُهُمْ إِلَّا قَلِيلٌ قلى فَلَا تُمَارِ فِيهِمْ﴾ — الكهف ٢٢',
    source: 'قيم القرآن · زينها قرآن (اختلاف)',
    disputed: true,
  ),
];

/// The ḍabṭ marks of the Madinah mushaf: the signs printed on the letters themselves,
/// which tell the reader the tajweed ruling without any colour.
const _kDabt = <WaqfMark>[
  WaqfMark(
    symbol: 'ۡ',
    name: 'رأس خاء صغيرة بلا نقطة',
    meaning: 'سكون الحرف وإظهاره.',
    example: '﴿أَنۡعَمۡتَ﴾ — الفاتحة ٧',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ن ق',
    name: 'ساكن بلا علامة سكون وبعده غير مشدد',
    meaning: 'الإخفاء أو الإدغام الناقص.',
    example: '﴿مِن قَبۡلُ﴾ — البقرة ٢٥',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ن ر',
    name: 'حرف بلا سكون وبعده مشدد',
    meaning: 'الإدغام الكامل.',
    example: '﴿مِن رَّبِّهِمۡ﴾ — البقرة ٥',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ۢ',
    name: 'ميم صغيرة',
    meaning: 'الإقلاب: تُقلب النون الساكنة ميمًا مخفاة عند الباء.',
    example: '﴿مِنۢ بَعۡدِ﴾ — البقرة ٢٧',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ٌ ٌ',
    name: 'تركيب حركتي التنوين',
    meaning: 'إظهار التنوين.',
    example: '﴿عَذَابٌ عَظِيمٞ﴾ — البقرة ٧',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ٌ ٌ',
    name: 'تتابع حركتي التنوين',
    meaning: 'إخفاء التنوين أو إدغامه.',
    example: '﴿غَفُورٞ رَّحِيمٌ﴾ — البقرة ١٧٣',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ۡ',
    name: 'صفر مستدير فوق حرف علة',
    meaning: 'حرف زائد لا يُنطق وصلًا ولا وقفًا.',
    example: '﴿عَصَواْ وَّكَانُواْ﴾ — البقرة ٦١',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: '۠',
    name: 'صفر مستطيل قائم فوق ألف',
    meaning: 'حرف زائد في الوصل، يُنطق في الوقف.',
    example: '﴿ٱلظُّنُونَا۠﴾ — الأحزاب ١٠',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ٰ',
    name: 'حرف صغير (ألف أو واو أو ياء)',
    meaning: 'حرف محذوف رسمًا يُنطق به.',
    example: '﴿مَٰلِكِ﴾ — الفاتحة ٤',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: '~',
    name: 'علامة المد',
    meaning: 'مد زائد على الطبيعي.',
    example: '﴿ٱلضَّآلِّينَ﴾ — الفاتحة ٧',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ۨ',
    name: 'نون صغيرة',
    meaning: 'نون محذوفة رسمًا تُنطق.',
    example: '﴿نُۨجِي﴾ — الأنبياء ٨٨',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
  WaqfMark(
    symbol: 'ۜ',
    name: 'سين صغيرة فوق الصاد',
    meaning: 'تُقرأ سينًا لحفص.',
    example: '﴿وَيَبۡصُۜطُ﴾ — البقرة ٢٤٥',
    source: 'علامات الضبط في مصحف المدينة (Online Quran)',
  ),
];

/// The تعانق الوقف sign: two groups of three dots, the way the mushaf prints it. Drawn
/// because neither bundled font carries U+2234.
class _TriDots extends StatelessWidget {
  final Color color;
  const _TriDots({required this.color});
  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
          width: 3.4,
          height: 3.4,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        );
    Widget group() => Column(mainAxisSize: MainAxisSize.min, children: [
          dot(),
          const SizedBox(height: 2),
          Row(mainAxisSize: MainAxisSize.min, children: [dot(), const SizedBox(width: 3), dot()]),
        ]);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      group(),
      const SizedBox(width: 6),
      group(),
    ]);
  }
}

class WaqfScreen extends StatelessWidget {
  const WaqfScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = dark ? kGold : const Color(0xFFB0863A);
    final body = TextStyle(fontFamily: 'Amiri', fontSize: 18, height: 1.7, color: cs.onSurface);
    final small = TextStyle(fontFamily: 'Amiri', fontSize: 13, height: 1.5, color: cs.onSurface.withOpacity(.62));

    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
          child: Row(children: [
            Container(width: 3, height: 20, color: tint),
            const SizedBox(width: 8),
            Text(t, style: TextStyle(fontFamily: 'Amiri', fontSize: 20, fontWeight: FontWeight.w700, color: tint)),
          ]),
        );

    Widget card(WaqfMark m) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: (m.disputed ? cs.error : cs.onSurface).withOpacity(.22)),
            color: cs.onSurface.withOpacity(.035),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 52,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tint.withOpacity(.65)),
                ),
                child: m.symbol == '∴ ∴'
                    ? _TriDots(color: tint)
                    : Text(m.symbol, style: TextStyle(fontFamily: 'KFGQPCHafs', fontSize: 22, color: tint)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(m.name,
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 17, fontWeight: FontWeight.w700, color: cs.onSurface)),
              ),
              if (m.disputed)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: cs.error.withOpacity(.7)),
                  ),
                  child: Text('اختلاف',
                      style: TextStyle(fontFamily: 'Amiri', fontSize: 12, color: cs.error)),
                ),
            ]),
            const SizedBox(height: 8),
            Text(m.meaning, style: body),
            if (m.example != null) ...[
              const SizedBox(height: 8),
              // the examples are printed in the mushaf's own Hafs font: it is the font that
              // places the Quranic marks (U+06E1 and friends) where they belong, and the
              // ayah is shown exactly as stored, never re-spaced or stripped
              Text(m.example!,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontFamily: 'KFGQPCHafs', fontSize: 19, height: 1.9, color: cs.onSurface.withOpacity(.9))),
            ],
            const SizedBox(height: 8),
            Text('المصدر: ${m.source}', style: small),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('علامات الوقف والتجويد',
          style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: tint.withOpacity(.08),
              border: Border.all(color: tint.withOpacity(.35)),
            ),
            child: Text(
              'هذه العلامات اصطلاحية وضعها العلماء لإرشاد القارئ إلى أفضل مواضع الوقف والوصل، وليست جزءًا من القرآن. '
              'كل معنى هنا منقول من مصدر منشور مذكور تحته، وما اختلفت فيه المصادر مكتوب صراحة أنه مختلف عليه.',
              style: body.copyWith(fontSize: 15, height: 1.6),
            ),
          ),
          head('علامات الوقف'),
          for (final m in _kWaqfAgreed) card(m),
          head('مواضع مختلف عليها بين المصادر'),
          for (final m in _kWaqfDisputed) card(m),
          head('علامات الضبط والتجويد في مصحف المدينة'),
          for (final m in _kDabt) card(m),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('المصادر: ${_kSources.values.join(' · ')}', style: small),
          ),
        ],
      ),
    );
  }
}
