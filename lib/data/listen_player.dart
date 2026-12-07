import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../core/notifications.dart';
import 'audio_controller.dart';
import 'listen_data.dart';
import 'listen_service.dart';

/// The screens' face for the background service: play, pause, seek, and which
/// track is loaded. The player itself, the notification and the lock-screen
/// controls belong to [ListenAudioHandler]; this class only relays.
class ListenPlayer extends ChangeNotifier {
  ListenPlayer._();
  static final ListenPlayer I = ListenPlayer._();

  ListenAudioHandler? _h;
  bool _bound = false;

  void attach(ListenAudioHandler h) {
    _h = h;
    if (_bound) return;
    _bound = true;
    h.player.playerStateStream.listen((_) => notifyListeners());
    h.player.positionStream.listen((_) => notifyListeners());
    // one sound at a time: if the reader starts a verse, this stops
    AudioController.I.player.playingStream.listen((p) {
      if (p && h.player.playing) h.pause();
    });
  }

  bool get available => _h != null;
  ListenTrack? get track => _h?.track;
  String? get collectionId => _h?.collectionId;
  bool get failed => _h?.failed ?? false;
  bool get isPlaying => _h?.player.playing ?? false;
  Duration get position => _h?.player.position ?? Duration.zero;
  Duration get duration => _h?.player.duration ?? Duration.zero;

  ListenEndMode get endMode => _h?.endMode ?? ListenEndMode.off;
  bool get hasNext => _h?.hasNext ?? false;
  bool get hasPrevious => _h?.hasPrevious ?? false;

  /// off -> auto-advance -> repeat one -> off
  void cycleEndMode() {
    _h?.cycleEndMode();
    notifyListeners();
  }

  Future<void> next() async {
    await _h?.next();
    final h = _h;
    if (h != null && h.collectionId != null && h.track != null) _postStatus(h.collectionId!, h.track!);
    notifyListeners();
  }

  Future<void> previous() async {
    await _h?.previous();
    final h = _h;
    if (h != null && h.collectionId != null && h.track != null) _postStatus(h.collectionId!, h.track!);
    notifyListeners();
  }

  /// Posts the ongoing «جاري الاستماع» card from the tap path itself.
  ///
  /// Deliberately not driven by a state stream: if this method ran, the card is
  /// posted, whatever the player or audio_service does afterwards. main.dart's
  /// stream listener stays only as a top-up for a track that changes without
  /// going through here.
  void _postStatus(String cid, ListenTrack t) {
    final sheikh = ListenLibrary.byId(cid)?.sheikh ?? '';
    unawaited(Notifications.showListenStatus(
        text: sheikh.isEmpty ? t.title : '$sheikh · ${t.title}'));
  }

  bool isCurrent(String cid, ListenTrack t) => collectionId == cid && track?.id == t.id;

  Future<void> toggle(String cid, ListenTrack t, {File? local}) async {
    final h = _h;
    if (h == null) return;
    if (isCurrent(cid, t)) {
      if (h.player.playing) {
        await h.pause();
      } else {
        // Resuming: the card is already there, but re-posting costs nothing and
        // covers the case where it was cleared.
        _postStatus(cid, t);
        await h.play();
      }
      notifyListeners();
      return;
    }
    // Posted before the audio is started, on purpose: the card must not depend on
    // anything downstream succeeding, and it must be there the moment he taps.
    _postStatus(cid, t);
    await AudioController.I.stop();
    await h.open(cid, t, local: local);
    // Nothing played, so nothing to keep a card for.
    if (h.failed) unawaited(Notifications.cancelListenStatus());
    notifyListeners();
  }

  Future<void> seek(Duration d) async => _h?.player.seek(d);

  Future<void> stop() async {
    await _h?.stop();
    unawaited(Notifications.cancelListenStatus());
    notifyListeners();
  }
}
