import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'stream_resolver.dart';

/// Extracts the best audio-only stream on the device (no server).
/// Tries several YouTube client identities, since YouTube blocks them
/// independently.
class YoutubeResolver implements StreamResolver {
  final YoutubeExplode _yt = YoutubeExplode();

  @override
  String get name => 'youtube_explode';

  static bool isYoutube(Uri u) {
    final h = u.host.toLowerCase();
    return h == 'youtu.be' ||
        h == 'youtube.com' ||
        h.endsWith('.youtube.com') ||
        h == 'music.youtube.com';
  }

  @override
  bool canHandle(Uri link) => isYoutube(link);

  static final _clientSets = <List<YoutubeApiClient>>[
    [YoutubeApiClient.androidVr],
    [YoutubeApiClient.ios],
    [YoutubeApiClient.tv],
    [YoutubeApiClient.android],
  ];

  @override
  Future<ResolvedStream> resolve(Uri link) async {
    final id = VideoId.parseVideoId(link.toString());
    if (id == null) throw const ResolveException('No video in this link.');
    Object? last;
    for (final clients in _clientSets) {
      try {
        final video = await _yt.videos.get(id);
        final manifest =
            await _yt.videos.streams.getManifest(id, ytClients: clients);
        final audio = manifest.audioOnly.sortByBitrate().last;
        return ResolvedStream(
          url: audio.url,
          title: video.title,
          author: video.author,
          duration: video.duration,
        );
      } catch (e) {
        last = e;
      }
    }
    throw ResolveException('$last');
  }
}
