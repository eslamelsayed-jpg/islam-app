import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../core/notifications.dart';
import 'listen_data.dart';
import 'listen_store.dart';

/// What the player does when a recording reaches its end.
enum ListenEndMode {
  /// stop where it is; nothing else starts
  off,

  /// go on to the next recording in the same list
  auto,

  /// play the same recording again from the beginning
  repeatOne,
}

/// The background audio service behind «للاستماع فقط».
///
/// Deliberately separate from the verse engine: this one owns a foreground
/// service and a media notification, so a whole-surah file keeps playing when
/// the app is left or the phone is locked, and the notification can stop it.
/// The verse player stays exactly as it was and never touches this service.
class ListenAudioHandler extends BaseAudioHandler {
  ListenAudioHandler() {
    _player.playbackEventStream.listen(_broadcast);
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) unawaited(_onCompleted());
    });
  }

  final AudioPlayer _player = AudioPlayer();
  AudioPlayer get player => _player;

  String? collectionId;
  ListenTrack? track;
  bool failed = false;

  /// Starts off: the first press of the end-behaviour button turns on
  /// auto-advance, the second repeats one file, the third turns it off again.
  ListenEndMode endMode = ListenEndMode.off;

  /// The app's own mark, handed to the system so the lock-screen and
  /// notification player tint from the app instead of its own default.
  Uri? _art;
  Future<Uri?> _artUri() async {
    if (_art != null) return _art;
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/listen_art.png');
      if (!f.existsSync() || f.lengthSync() == 0) {
        final d = await rootBundle.load('assets/branding/logo.png');
        await f.writeAsBytes(d.buffer.asUint8List(), flush: true);
      }
      _art = Uri.file(f.path);
    } catch (_) {
      _art = null;
    }
    return _art;
  }

  String _artistOf(String cid) => ListenLibrary.byId(cid)?.sheikh ?? '';
  String _albumOf(String cid) => ListenLibrary.byId(cid)?.title ?? '';

  int get _index {
    final cid = collectionId;
    final t = track;
    if (cid == null || t == null) return -1;
    final c = ListenLibrary.byId(cid);
    if (c == null) return -1;
    return c.tracks.indexWhere((x) => x.id == t.id);
  }

  bool get hasNext {
    final cid = collectionId;
    final c = cid == null ? null : ListenLibrary.byId(cid);
    final i = _index;
    return c != null && i >= 0 && i + 1 < c.tracks.length;
  }

  bool get hasPrevious => _index > 0;

  Future<void> open(String cid, ListenTrack t, {File? local}) async {
    collectionId = cid;
    track = t;
    failed = false;
    mediaItem.add(MediaItem(
      id: '$cid/${t.id}',
      title: t.title,
      artist: _artistOf(cid),
      album: _albumOf(cid),
      artUri: await _artUri(),
    ));
    try {
      if (local != null && await local.exists()) {
        await _player.setFilePath(local.path);
      } else {
        await _player.setUrl(t.url, headers: t.headers);
      }
      // the real length of the file, so the system player shows it instead of
      // a default of its own
      final d = _player.duration;
      final cur = mediaItem.value;
      if (d != null && d > Duration.zero && cur != null) {
        mediaItem.add(cur.copyWith(duration: d));
      }
      await play();
      _push();
    } catch (_) {
      failed = true;
      await _player.stop();
      _push();
    }
  }

  Future<void> next() async {
    final cid = collectionId;
    final c = cid == null ? null : ListenLibrary.byId(cid);
    final i = _index;
    if (c == null || i < 0 || i + 1 >= c.tracks.length) return;
    final t = c.tracks[i + 1];
    await open(cid!, t, local: ListenStore.I.fileFor(cid, t));
  }

  Future<void> previous() async {
    final cid = collectionId;
    final c = cid == null ? null : ListenLibrary.byId(cid);
    final i = _index;
    if (c == null || i <= 0) return;
    final t = c.tracks[i - 1];
    await open(cid!, t, local: ListenStore.I.fileFor(cid, t));
  }

  /// End of a file. At the end of the list there is nowhere to advance to, so
  /// auto-advance stops there too instead of wrapping round to the first one.
  Future<void> _onCompleted() async {
    switch (endMode) {
      case ListenEndMode.auto:
        if (hasNext) {
          await next();
        } else {
          await _park();
        }
      case ListenEndMode.repeatOne:
        await _player.seek(Duration.zero);
        await _player.play();
      case ListenEndMode.off:
        await _park();
    }
  }

  Future<void> _park() async {
    await _player.pause();
    await _player.seek(Duration.zero);
  }

  /// The notification's buttons, laid out left to right by the system:
  /// previous, play/pause, next, then the end-behaviour toggle. The collapsed
  /// row keeps the first three; the toggle sits in the expanded row.
  MediaControl get _endControl => switch (endMode) {
        ListenEndMode.off => MediaControl.custom(
            androidIcon: 'drawable/ic_listen_repeat_off',
            label: 'إعادة: متوقفة',
            name: 'endMode'),
        ListenEndMode.auto => MediaControl.custom(
            androidIcon: 'drawable/ic_listen_repeat',
            label: 'إعادة: السورة التالية تلقائياً',
            name: 'endMode'),
        ListenEndMode.repeatOne => MediaControl.custom(
            androidIcon: 'drawable/ic_listen_repeat_one',
            label: 'إعادة: نفس السورة',
            name: 'endMode'),
      };

  void _broadcast(PlaybackEvent e) => _push();

  void _push() {
    final playing = _player.playing;
    final items = <MediaControl>[];
    final compact = <int>[];
    if (hasPrevious) {
      compact.add(items.length);
      items.add(MediaControl.skipToPrevious);
    }
    compact.add(items.length);
    items.add(playing ? MediaControl.pause : MediaControl.play);
    if (hasNext) {
      compact.add(items.length);
      items.add(MediaControl.skipToNext);
    }
    items.add(_endControl);
    playbackState.add(playbackState.value.copyWith(
      controls: items,
      systemActions: const {MediaAction.seek, MediaAction.skipToNext, MediaAction.skipToPrevious},
      androidCompactActionIndices: compact,
      processingState: switch (_player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    ));
  }

  /// Same cycle as the button in the app's own bar, so the notification and
  /// the screen never disagree.
  void cycleEndMode() {
    endMode = switch (endMode) {
      ListenEndMode.off => ListenEndMode.auto,
      ListenEndMode.auto => ListenEndMode.repeatOne,
      ListenEndMode.repeatOne => ListenEndMode.off,
    };
    _push();
  }

  @override
  Future<void> skipToNext() => next();

  @override
  Future<void> skipToPrevious() => previous();

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'endMode') {
      cycleEndMode();
      return;
    }
    return super.customAction(name, extras);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    collectionId = null;
    track = null;
    // The two paths that reach here are the ones that mean "he is done": the
    // close button on the bar (ListenPlayer.stop) and Android telling the service
    // the app was swiped away (onTaskRemoved). Both must clear the status card.
    await Notifications.cancelListenStatus();
    await super.stop();
  }

  /// Swiping the app out of the recents list. Android tells the service the
  /// task is gone; nothing else does: home, back and the lock button leave the
  /// task in place, so the sound and the notification carry on. Going idle is
  /// what makes audio_service stop the Android service and drop the
  /// notification with it.
  @override
  Future<void> onTaskRemoved() => stop();
}
