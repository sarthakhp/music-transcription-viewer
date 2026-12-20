import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'stream_resolver.dart';
import 'youtube_resolver.dart';

/// Android-only fallback: NewPipe Extractor through a platform channel.
/// Used when youtube_explode is blocked or broken.
class NewPipeResolver implements StreamResolver {
  static const _channel = MethodChannel('music_transcriber/newpipe');

  @override
  String get name => 'newpipe';

  @override
  bool canHandle(Uri link) =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      YoutubeResolver.isYoutube(link);

  @override
  Future<ResolvedStream> resolve(Uri link) async {
    try {
      final m = await _channel
          .invokeMapMethod<String, Object?>('resolve', {'url': link.toString()});
      if (m == null) throw ResolveException('NewPipe returned nothing');
      return ResolvedStream(
        url: Uri.parse(m['url'] as String),
        title: (m['title'] as String?) ?? 'YouTube',
        author: m['author'] as String?,
        duration: Duration(seconds: (m['duration'] as num?)?.toInt() ?? 0),
        thumbnailUrl: m['thumbnail'] as String?,
      );
    } on PlatformException catch (e) {
      throw ResolveException('${e.message}');
    }
  }
}
