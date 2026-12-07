import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'listen_data.dart';

/// Offline copies of the «للاستماع فقط» recordings: one file per track, kept in
/// its own folder so nothing here mixes with the per-verse audio of the reader.
class ListenStore extends ChangeNotifier {
  ListenStore._();
  static final ListenStore I = ListenStore._();

  Directory? _root;
  final Set<String> _have = {};
  final Map<String, double> progress = {};

  bool get ready => _root != null;
  String _key(String cid, String tid) => '$cid/$tid';

  Future<void> init() async {
    if (_root != null) return;
    try {
      final d = await getApplicationDocumentsDirectory();
      final root = Directory('${d.path}/listen');
      await root.create(recursive: true);
      for (final c in root.listSync()) {
        if (c is! Directory) continue;
        final cid = c.uri.pathSegments.where((s) => s.isNotEmpty).last;
        for (final f in c.listSync()) {
          if (f is! File) continue;
          final n = f.uri.pathSegments.last;
          if (!n.endsWith('.mp3')) continue;
          _have.add('$cid/${n.substring(0, n.length - 4)}');
        }
      }
      _root = root;
    } catch (_) {
      // storage unavailable: downloads stay disabled, streaming still works
    }
    notifyListeners();
  }

  File? fileFor(String cid, ListenTrack t) =>
      _root == null ? null : File('${_root!.path}/$cid/${t.id}.mp3');

  bool has(String cid, ListenTrack t) => _have.contains(_key(cid, t.id));
  bool isBusy(String cid, ListenTrack t) => progress.containsKey(_key(cid, t.id));

  Future<bool> download(String cid, ListenTrack t) async {
    final dest = fileFor(cid, t);
    if (dest == null || isBusy(cid, t)) return false;
    final k = _key(cid, t.id);
    progress[k] = 0;
    notifyListeners();
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    var ok = false;
    try {
      final req = await c.getUrl(Uri.parse(t.url));
      final h = t.headers;
      if (h != null) h.forEach(req.headers.set);
      final res = await req.close();
      if (res.statusCode == 200) {
        await dest.parent.create(recursive: true);
        final tmp = File('${dest.path}.part');
        final sink = tmp.openWrite();
        final total = res.contentLength;
        var got = 0;
        await for (final chunk in res) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) {
            progress[k] = got / total;
            notifyListeners();
          }
        }
        await sink.flush();
        await sink.close();
        if (await tmp.length() < 1024) {
          await tmp.delete();
        } else {
          await tmp.rename(dest.path);
          _have.add(k);
          ok = true;
        }
      } else {
        await res.drain<void>();
      }
    } catch (_) {
      ok = false;
    } finally {
      progress.remove(k);
      c.close(force: true);
      notifyListeners();
    }
    return ok;
  }

  Future<void> delete(String cid, ListenTrack t) async {
    final f = fileFor(cid, t);
    try {
      if (f != null && await f.exists()) await f.delete();
    } catch (_) {}
    _have.remove(_key(cid, t.id));
    notifyListeners();
  }
}
