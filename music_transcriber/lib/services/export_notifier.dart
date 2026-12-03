import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android notification for a running export (progress bar, then "complete").
/// A no-op everywhere else.
class ExportNotifier {
  static const _channel = MethodChannel('music_transcriber/export_notify');
  static int _lastPercent = -1;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> progress(String title, double fraction) async {
    final percent = (fraction * 100).round();
    if (percent == _lastPercent) return;
    _lastPercent = percent;
    await _send(title, percent, done: false, failed: false);
  }

  static Future<void> finished(String title, {bool failed = false}) async {
    _lastPercent = -1;
    await _send(title, 100, done: !failed, failed: failed);
  }

  static Future<void> _send(String title, int percent,
      {required bool done, required bool failed}) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod('update', {
        'title': title,
        'percent': percent,
        'done': done,
        'failed': failed,
      });
    } catch (_) {}
  }
}
