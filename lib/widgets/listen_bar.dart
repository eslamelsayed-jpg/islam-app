import 'package:flutter/material.dart';
import '../data/listen_service.dart' show ListenEndMode;
import '../data/quran_repository.dart' show arabicNum;
import 'logo_mark.dart' show kGold;

/// Position and total as the app writes numbers: Arabic-Indic digits, minutes
/// and seconds.
String listenFmt(Duration d) =>
    '${arabicNum(d.inMinutes)}:${arabicNum(d.inSeconds % 60).padLeft(2, '٠')}';

/// The bar that sits under the recording list while a file is loaded: the
/// surah, its position and real length, the controls and a seek slider.
///
/// Right to left: the end-behaviour button on the far right, then next, play
/// or pause in the middle, previous, and close on the far left. Every colour
/// comes from the app's own scheme and the gold used across the reading
/// screens, so it looks like the rest of the app in both modes.
class ListenBar extends StatelessWidget {
  final String title;
  final Duration position;
  final Duration duration;
  final bool playing;
  final bool failed;
  final ListenEndMode endMode;
  final bool hasNext;
  final bool hasPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onCycleEndMode;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onClose;

  const ListenBar({
    super.key,
    required this.title,
    required this.position,
    required this.duration,
    required this.playing,
    required this.failed,
    required this.endMode,
    required this.hasNext,
    required this.hasPrevious,
    required this.onPlayPause,
    required this.onNext,
    required this.onPrevious,
    required this.onCycleEndMode,
    required this.onSeek,
    required this.onClose,
  });

  static const _labels = {
    ListenEndMode.off: 'عند نهاية السورة: يتوقف',
    ListenEndMode.auto: 'عند نهاية السورة: ينتقل إلى التالية',
    ListenEndMode.repeatOne: 'عند نهاية السورة: يعيدها من جديد',
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final on = endMode != ListenEndMode.off;
    final max = duration.inMilliseconds.toDouble();
    final val = position.inMilliseconds.toDouble().clamp(0.0, max <= 0 ? 0.0 : max);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        border: Border(top: BorderSide(color: kGold.withOpacity(.45), width: 1.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(children: [
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Text(
                failed ? 'تعذّر تشغيل هذا الملف الآن' : '${listenFmt(position)} / ${listenFmt(duration)}',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 11.5,
                  color: failed ? cs.error : cs.onSurfaceVariant,
                ),
              ),
            ]),
          ),
          Row(children: [
            IconButton(
              tooltip: _labels[endMode],
              icon: Icon(
                endMode == ListenEndMode.repeatOne ? Icons.repeat_one : Icons.repeat,
                size: 24,
                color: on ? kGold : cs.onSurface.withOpacity(.30),
              ),
              onPressed: onCycleEndMode,
            ),
            const Spacer(),
            IconButton(
              tooltip: 'السورة التالية',
              icon: Icon(Icons.skip_next,
                  size: 30, color: hasNext ? cs.onSurface.withOpacity(.85) : cs.onSurface.withOpacity(.20)),
              onPressed: hasNext ? onNext : null,
            ),
            IconButton(
              tooltip: playing ? 'إيقاف مؤقت' : 'تشغيل',
              icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: kGold, size: 38),
              onPressed: onPlayPause,
            ),
            IconButton(
              tooltip: 'السورة السابقة',
              icon: Icon(Icons.skip_previous,
                  size: 30, color: hasPrevious ? cs.onSurface.withOpacity(.85) : cs.onSurface.withOpacity(.20)),
              onPressed: hasPrevious ? onPrevious : null,
            ),
            const Spacer(),
            IconButton(
              tooltip: 'إغلاق',
              icon: Icon(Icons.close, color: cs.onSurfaceVariant),
              onPressed: onClose,
            ),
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
