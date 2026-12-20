/// A playable audio stream found for a shared link.
class ResolvedStream {
  final Uri url;
  final String title;
  final String? author;
  final Duration? duration;
  final String? thumbnailUrl;
  final Map<String, String> headers;
  const ResolvedStream({
    required this.url,
    required this.title,
    this.author,
    this.duration,
    this.thumbnailUrl,
    this.headers = const {},
  });
}

class ResolveException implements Exception {
  final String message;
  const ResolveException(this.message);
  @override
  String toString() => message;
}

/// Turns a shared link into a stream the player can open. Several can be
/// chained (see [ResolverChain]) so one breaking does not stop playback.
abstract class StreamResolver {
  String get name;
  bool canHandle(Uri link);
  Future<ResolvedStream> resolve(Uri link);
}

/// Tries each resolver in order and returns the first success.
class ResolverChain {
  final List<StreamResolver> resolvers;
  const ResolverChain(this.resolvers);

  Future<ResolvedStream> resolve(Uri link) async {
    final errors = <String>[];
    for (final r in resolvers.where((r) => r.canHandle(link))) {
      try {
        return await r.resolve(link).timeout(const Duration(seconds: 20));
      } catch (e) {
        errors.add('${r.name}: $e');
      }
    }
    if (errors.isEmpty) throw const ResolveException('Unsupported link.');
    throw ResolveException(
        'Could not get audio for this link.\n${errors.join('\n')}');
  }
}
