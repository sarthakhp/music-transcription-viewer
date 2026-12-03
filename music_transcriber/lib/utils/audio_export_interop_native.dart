import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

/// Android has no offline pitch/tempo renderer of its own, so the export runs
/// the same Web Audio + SoundTouch + lamejs pipeline as the website inside a
/// hidden WebView (see assets/export/).
Future<Uint8List> jsExportMp3(
  Uint8List bytes, {
  required int semitones,
  required double speed,
  void Function(double progress)? onProgress,
  double? startSeconds,
  double? endSeconds,
}) async {
  final lame = await rootBundle.loadString('assets/export/lame.min.js');
  final processor = await rootBundle.loadString('assets/export/soundtouch-processor.js');
  final runner = await rootBundle.loadString('assets/export/phone_export.js');

  final ready = Completer<void>();
  final done = Completer<Uint8List>();
  final out = BytesBuilder();

  final controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..addJavaScriptChannel('Export', onMessageReceived: (m) {
      final msg = m.message;
      if (msg == 'ready') {
        if (!ready.isCompleted) ready.complete();
      } else if (msg.startsWith('p:')) {
        onProgress?.call(double.parse(msg.substring(2)));
      } else if (msg.startsWith('d:')) {
        out.add(base64Decode(msg.substring(2)));
      } else if (msg == 'done') {
        onProgress?.call(1.0);
        if (!done.isCompleted) done.complete(out.takeBytes());
      } else if (msg.startsWith('e:')) {
        final err = Exception(msg.substring(2));
        if (!ready.isCompleted) ready.completeError(err);
        if (!done.isCompleted) done.completeError(err);
      }
    });

  final html = '<!doctype html><html><body>'
      '<script type="text/plain" id="proc">$processor</script>'
      '<script>$lame</script><script>$runner</script></body></html>';
  await controller.loadHtmlString(html, baseUrl: 'https://export.local/');
  await ready.future.timeout(const Duration(seconds: 20));

  // Multiple of 3 bytes so each chunk's base64 has no padding and decodes alone.
  const chunkSize = 3 * 256 * 1024;
  for (var i = 0; i < bytes.length; i += chunkSize) {
    final end = i + chunkSize < bytes.length ? i + chunkSize : bytes.length;
    await controller.runJavaScript("feed('${base64Encode(bytes.sublist(i, end))}')");
  }
  await controller.runJavaScript('run($semitones, $speed, ${startSeconds ?? 0}, ${endSeconds ?? 0})');
  return done.future;
}
