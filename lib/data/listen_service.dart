import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'listen_data.dart';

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
      if (s == ProcessingState.completed) {
        _player.pause();
        _player.seek(Duration.zero);
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();
  AudioPlayer get player => _player;

  String? collectionId;
  ListenTrack? track;
  bool failed = false;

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
        await _player.setUrl(t.url);
      }
      // the real length of the file, so the system player shows it instead of
      // a default of its own
      final d = _player.duration;
      final cur = mediaItem.value;
      if (d != null && d > Duration.zero && cur != null) {
        mediaItem.add(cur.copyWith(duration: d));
      }
      await play();
    } catch (_) {
      failed = true;
      await _player.stop();
    }
  }

  void _broadcast(PlaybackEvent e) {
    final playing = _player.playing;
    playbackState.add(playbackState.value.copyWith(
      controls: [if (playing) MediaControl.pause else MediaControl.play, MediaControl.stop],
      systemActions: const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1],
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
    await super.stop();
  }
}
