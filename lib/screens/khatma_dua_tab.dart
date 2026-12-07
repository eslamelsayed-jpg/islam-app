import 'package:flutter/material.dart';
import '../data/quran_repository.dart' show arabicNum;
import '../widgets/logo_mark.dart' show kGold;

/// The «دعاء ختم القرآن» tab of the khatmah section.
///
/// The body is the circulated du'a of completing the Qur'an, copied paragraph for
/// paragraph from the page that publishes it, in that page's own vocalisation.
/// Two kinds of change were made, both recorded here rather than left silent:
/// (1) words the page runs together («مانسيت»، «ماجهلت»، «ماتحول»، «ماتبلغنا»،
/// «ماتهون»، «ماأحييتنا»، «يارب»، «ياأرحم») are written as two words;
/// (2) six harakat the page dropped are restored: وَخَيْرَ، وَأَجِرْنَا، تَجْعَلْ،
/// وَاجْعَلْهُ، المَسْأَلَةِ، بِالْقُرْآنِ. Nothing else was touched.
/// The ۞ marks the page puts between paragraphs are a layout device, not part of
/// the text, so they are not reproduced.
///
/// No specific wording for the du'a of the khatm is established from the Prophet
/// (Ibn Baz, مجموع الفتاوى 11/358); what is established is making du'a after
/// finishing the Qur'an. The single line under the du'a says exactly that.
class KhatmaDuaTab extends StatelessWidget {
  const KhatmaDuaTab({super.key});

  static const List<String> dua = [
    'اللَّهُمَّ ارْحَمْنِي بِالْقُرْآنِ وَاجْعَلْهُ لِي إِمَاماً وَنُوراً وَهُدًى وَرَحْمَةً',
    'اللَّهُمَّ ذَكِّرْنِي مِنْهُ مَا نَسِيتُ وَعَلِّمْنِي مِنْهُ مَا جَهِلْتُ وَارْزُقْنِي تِلاَوَتَهُ آنَاءَ اللَّيْلِ وَأَطْرَافَ النَّهَارِ وَاجْعَلْهُ لِي حُجَّةً يَا رَبَّ العَالَمِينَ',
    'اللَّهُمَّ أَصْلِحْ لِي دِينِي الَّذِي هُوَ عِصْمَةُ أَمْرِي وَأَصْلِحْ لِي دُنْيَايَ الَّتِي فِيهَا مَعَاشِي وَأَصْلِحْ لِي آخِرَتِي الَّتِي فِيهَا مَعَادِي وَاجْعَلِ الحَيَاةَ زِيَادَةً لِي فِي كُلِّ خَيْرٍ وَاجْعَلِ المَوْتَ رَاحَةً لِي مِنْ كُلِّ شَرٍّ',
    'اللَّهُمَّ اجْعَلْ خَيْرَ عُمْرِي آخِرَهُ وَخَيْرَ عَمَلِي خَوَاتِمَهُ وَخَيْرَ أَيَّامِي يَوْمَ أَلْقَاكَ فِيهِ',
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِيشَةً هَنِيَّةً وَمِيتَةً سَوِيَّةً وَمَرَدًّا غَيْرَ مُخْزٍ وَلاَ فَاضِحٍ',
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ المَسْأَلَةِ وَخَيْرَ الدُّعَاءِ وَخَيْرَ النَّجَاحِ وَخَيْرَ العِلْمِ وَخَيْرَ العَمَلِ وَخَيْرَ الثَّوَابِ وَخَيْرَ الحَيَاةِ وَخَيْرَ المَمَاتِ وَثَبِّتْنِي وَثَقِّلْ مَوَازِينِي وَحَقِّقْ إِيمَانِي وَارْفَعْ دَرَجَتِي وَتَقَبَّلْ صَلاَتِي وَاغْفِرْ خَطِيئَاتِي وَأَسْأَلُكَ العُلَا مِنَ الجَنَّةِ',
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ مُوجِبَاتِ رَحْمَتِكَ وَعَزَائِمَ مَغْفِرَتِكَ وَالسَّلاَمَةَ مِنْ كُلِّ إِثْمٍ وَالغَنِيمَةَ مِنْ كُلِّ بِرٍّ وَالفَوْزَ بِالجَنَّةِ وَالنَّجَاةَ مِنَ النَّارِ',
    'اللَّهُمَّ أَحْسِنْ عَاقِبَتَنَا فِي الأُمُورِ كُلِّهَا وَأَجِرْنَا مِنْ خِزْيِ الدُّنْيَا وَعَذَابِ الآخِرَةِ',
    'اللَّهُمَّ اقْسِمْ لَنَا مِنْ خَشْيَتِكَ مَا تَحُولُ بِهِ بَيْنَنَا وَبَيْنَ مَعْصِيَتِكَ وَمِنْ طَاعَتِكَ مَا تُبَلِّغُنَا بِهَا جَنَّتَكَ وَمِنَ اليَقِينِ مَا تُهَوِّنُ بِهِ عَلَيْنَا مَصَائِبَ الدُّنْيَا وَمَتِّعْنَا بِأَسْمَاعِنَا وَأَبْصَارِنَا وَقُوَّتِنَا مَا أَحْيَيْتَنَا وَاجْعَلْهُ الوَارِثَ مِنَّا وَاجْعَلْ ثَأْرَنَا عَلَى مَنْ ظَلَمَنَا وَانْصُرْنَا عَلَى مَنْ عَادَانَا وَلاَ تَجْعَلْ مُصِيبَتَنَا فِي دِينِنَا وَلاَ تَجْعَلِ الدُّنْيَا أَكْبَرَ هَمِّنَا وَلَا مَبْلَغَ عِلْمِنَا وَلاَ تُسَلِّطْ عَلَيْنَا مَنْ لَا يَرْحَمُنَا',
    'اللَّهُمَّ لَا تَدَعْ لَنَا ذَنْبًا إِلَّا غَفَرْتَهُ وَلَا هَمَّا إِلَّا فَرَّجْتَهُ وَلَا دَيْنًا إِلَّا قَضَيْتَهُ وَلَا حَاجَةً مِنْ حَوَائِجِ الدُّنْيَا وَالآخِرَةِ إِلَّا قَضَيْتَهَا يَا أَرْحَمَ الرَّاحِمِينَ',
    'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ وَصَلَّى اللهُ عَلَى سَيِّدِنَا وَنَبِيِّنَا مُحَمَّدٍ وَعَلَى آلِهِ وَأَصْحَابِهِ الأَخْيَارِ وَسَلَّمَ تَسْلِيمًا كَثِيراً.',
  ];

  static List<String> get sources => [
        'ابن باز، مجموع الفتاوى، ${arabicNum(11)}/${arabicNum(358)}: لا يثبت دعاء معيّن لختم القرآن، ويُشرع الدعاء بعده.',
      ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // ── the du'a itself ──
        Card(
          elevation: 0,
          color: cs.surfaceContainerHighest.withOpacity(.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: kGold.withOpacity(.45)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Column(children: [
              for (final (i, p) in dua.indexed) ...[
                if (i > 0) const SizedBox(height: 18),
                Text(
                  p,
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontFamily: 'KFGQPCHafs',
                    fontWeight: FontWeight.w400,
                    fontSize: 21,
                    height: 2.05,
                    letterSpacing: 0,
                    color: cs.onSurface.withOpacity(.94),
                  ),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 14),

        // ── one honest line, then its citation ──
        Text(
          'لا يثبت عن النبي صلى الله عليه وسلم دعاءٌ معيّن لختم القرآن، والثابت استحباب الدعاء بعد إتمامه.',
          textAlign: TextAlign.right,
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.7, color: cs.onSurface.withOpacity(.7)),
        ),
        const SizedBox(height: 10),
        Text(
          'المصدر',
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, height: 1.4, color: kGold, fontWeight: FontWeight.w700),
        ),
        for (final s in sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('•', style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.5, color: kGold, fontWeight: FontWeight.w500)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, height: 1.5, color: kGold, fontWeight: FontWeight.w500),
                ),
              ),
            ]),
          ),
      ],
    );
  }
}
