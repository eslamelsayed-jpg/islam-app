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
    notifyListeners();
  }

  Future<void> previous() async {
    await _h?.previous();
    notifyListeners();
  }

  bool isCurrent(String cid, ListenTrack t) => collectionId == cid && track?.id == t.id;

  Future<void> toggle(String cid, ListenTrack t, {File? local}) async {
    final h = _h;
    if (h == null) return;
    // Android 13+ drops the media notification until the permission is granted,
    // and nothing else in the app asks for it during playback. Ask once, here.
    unawaited(_askNotificationsOnce());
    if (isCurrent(cid, t)) {
      if (h.player.playing) {
        await h.pause();
      } else {
        await h.play();
      }
      notifyListeners();
      return;
    }
    await AudioController.I.stop();
    await h.open(cid, t, local: local);
    notifyListeners();
  }

  static bool _askedNotifications = false;

  static Future<void> _askNotificationsOnce() async {
    if (_askedNotifications) return;
    _askedNotifications = true;
    try {
      await Notifications.requestPermissions();
    } catch (_) {}
  }

  Future<void> seek(Duration d) async => _h?.player.seek(d);

  Future<void> stop() async {
    await _h?.stop();
    notifyListeners();
  }
}
