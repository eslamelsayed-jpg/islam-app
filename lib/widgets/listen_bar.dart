import 'package:flutter/material.dart';
import '../data/quran_repository.dart' show arabicNum;
import 'logo_mark.dart' show kGold;

/// Position and total as the app writes numbers: Arabic-Indic digits, minutes
/// and seconds.
String listenFmt(Duration d) =>
    '${arabicNum(d.inMinutes)}:${arabicNum(d.inSeconds % 60).padLeft(2, '٠')}';

/// The bar that sits under the recording list while a file is loaded: the
/// surah, its position and real length, and a seek slider.
///
/// It takes every colour from the app's own scheme and the gold used across
/// the reading screens, so it looks like the rest of the app in both modes.
class ListenBar extends StatelessWidget {
  final String title;
  final Duration position;
  final Duration duration;
  final bool playing;
  final bool failed;
  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onClose;

  const ListenBar({
    super.key,
    required this.title,
    required this.position,
    required this.duration,
    required this.playing,
    required this.failed,
    required this.onPlayPause,
    required this.onSeek,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final max = duration.inMilliseconds.toDouble();
    final val = position.inMilliseconds.toDouble().clamp(0.0, max <= 0 ? 0.0 : max);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        border: Border(top: BorderSide(color: kGold.withOpacity(.45), width: 1.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            IconButton(
              icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: kGold, size: 34),
              onPressed: onPlayPause,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w600)),
                  Text(
                    failed ? 'تعذّر تشغيل هذا الملف الآن' : '${listenFmt(position)} / ${listenFmt(duration)}',
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 11.5,
                      color: failed ? cs.error : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(icon: Icon(Icons.close, color: cs.onSurfaceVariant), onPressed: onClose),
          ]),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: kGold,
              inactiveTrackColor: cs.onSurface.withOpacity(.18),
              thumbColor: kGold,
              overlayColor: kGold.withOpacity(.15),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: val,
              max: max <= 0 ? 1 : max,
              onChanged: max <= 0 ? null : (v) => onSeek(Duration(milliseconds: v.round())),
            ),
          ),
        ],
      ),
    );
  }
}
