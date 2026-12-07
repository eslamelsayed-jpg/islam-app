import 'package:flutter/services.dart';

/// Whether Android is allowed to kill the app to save power, and the request
/// that asks for the exemption.
///
/// The listening service runs in the foreground, which is what keeps the sound
/// alive when the app is left. The exemption is the other half on phones that
/// manage power aggressively (Xiaomi's MIUI most of all): without it the system
/// freezes or kills a playing app after a while.
///
/// The two calls go to a small channel in MainActivity, because neither has a
/// Dart API of its own.
class Battery {
  static const _channel = MethodChannel('app.islam.quran_app/battery');

  /// True when the app is exempt from battery optimisation. False on any
  /// failure, so the tile offers the request instead of claiming a state it
  /// could not read.
  static Future<bool> isExempt() async {
    try {
      return await _channel.invokeMethod<bool>('isExempt') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system's exemption dialog. Returns which page was opened:
  /// 'request' for the standard dialog, 'miui' or 'miui_autostart' for Xiaomi's
  /// own battery pages, 'settings' for the app's page, or 'failed'.
  static Future<String> requestExempt() async {
    try {
      return await _channel.invokeMethod<String>('requestExempt') ?? 'failed';
    } catch (e) {
      return 'failed: $e';
    }
  }
}
