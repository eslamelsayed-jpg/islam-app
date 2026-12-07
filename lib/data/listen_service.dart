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
  /// previous, play/pause, next, stop, then the end-behaviour toggle. The
  /// collapsed row keeps the first three; the rest sit in the expanded row.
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

  /// One media button, drawn with one of this app's own icons.
  ///
  /// audio_service's ready-made controls (MediaControl.pause and the rest) name
  /// drawables that live inside the plugin, and the release build shrinks
  /// resources: a drawable the shrinker can only find by name in a Dart string
  /// is removed, getIdentifier then returns 0, and an action built with icon 0
  /// draws no button at all. Every icon named here is a vector in this app's
  /// res/drawable and is listed in res/raw/keep.xml.
  static MediaControl _button(String icon, String label, MediaAction action) =>
      MediaControl(androidIcon: 'drawable/$icon', label: label, action: action);

  void _push() {
    final playing = _player.playing;
    final items = <MediaControl>[];
    final compact = <int>[];
    if (hasPrevious) {
      compact.add(items.length);
      items.add(_button('ic_listen_prev', 'السابق', MediaAction.skipToPrevious));
    }
    compact.add(items.length);
    items.add(playing
        ? _button('ic_listen_pause', 'إيقاف مؤقت', MediaAction.pause)
        : _button('ic_listen_play', 'تشغيل', MediaAction.play));
    if (hasNext) {
      compact.add(items.length);
      items.add(_button('ic_listen_next', 'التالي', MediaAction.skipToNext));
    }
    // Stop closes the card and the service: the button he is missing. On Android
    // 13 and later audio_service turns a stop control into the session's own
    // stop action, which is the slot the system draws its close button in.
    items.add(_button('ic_listen_stop', 'إيقاف', MediaAction.stop));
    // Last on purpose. The toggle is a custom action, audio_service keeps custom
    // actions out of the notification's action list, and the compact indices
    // above are positions in that list, so nothing may come after this.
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
    // The cards go first, before anything that awaits the player or the plugin.
    // The close button, the app's own stop button and the swipe-out all reach
    // here, and a card that outlives the sound is the bug he just reported.
    // audio_service removes its own notification only when the platform stop
    // runs (AudioService.stop -> deactivateMediaSession -> cancel), which is
    // after this point, so this call is what makes it certain.
    Notifications.cancelListenCards();
    try {
      await _player.stop();
    } catch (_) {}
    collectionId = null;
    track = null;
    await super.stop();
  }

  /// Swiping the app out of the recents list. Android calls this on the service
  /// and audio_service forwards it here; the process can be torn down before a
  /// single await returns, so both cards are cancelled synchronously first, then
  /// the player, then the service. Home, back and the lock button never reach
  /// this: the task stays alive, so the sound and the card carry on.
  @override
  Future<void> onTaskRemoved() async {
    Notifications.cancelListenCards();
    await stop();
  }
}
