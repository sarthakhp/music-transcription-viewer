import 'package:flutter_test/flutter_test.dart';
import 'package:music_transcriber/services/quick_play/stream_resolver.dart';
import 'package:music_transcriber/services/quick_play/youtube_resolver.dart';

class _Fake implements StreamResolver {
  final bool fails;
  final bool handles;
  int calls = 0;
  _Fake({this.fails = false, this.handles = true});
  @override
  String get name => 'fake';
  @override
  bool canHandle(Uri link) => handles;
  @override
  Future<ResolvedStream> resolve(Uri link) async {
    calls++;
    if (fails) throw Exception('boom');
    return ResolvedStream(url: Uri.parse('https://a/b'), title: 't');
  }
}

void main() {
  final link = Uri.parse('https://youtu.be/x');

  test('chain falls back to the next resolver', () async {
    final bad = _Fake(fails: true), good = _Fake();
    final r = await ResolverChain([bad, good]).resolve(link);
    expect(r.title, 't');
    expect(bad.calls, 1);
  });

  test('chain reports every failure', () async {
    expect(ResolverChain([_Fake(fails: true)]).resolve(link),
        throwsA(isA<ResolveException>()));
  });

  test('chain skips resolvers that cannot handle the link', () async {
    final skipped = _Fake(handles: false);
    await expectLater(
        ResolverChain([skipped]).resolve(link), throwsA(isA<ResolveException>()));
    expect(skipped.calls, 0);
  });

  test('isYoutube', () {
    for (final u in [
      'https://youtu.be/abc',
      'https://www.youtube.com/watch?v=abc',
      'https://music.youtube.com/watch?v=abc',
      'https://m.youtube.com/watch?v=abc',
    ]) {
      expect(YoutubeResolver.isYoutube(Uri.parse(u)), isTrue, reason: u);
    }
    expect(YoutubeResolver.isYoutube(Uri.parse('https://example.com/x')), isFalse);
  });

  test('extracts the id from watch, music, shorts, share and live links', () {
    const id = 'dQw4w9WgXcQ';
    for (final u in [
      'https://www.youtube.com/watch?v=$id',
      'https://music.youtube.com/watch?v=$id&si=abc',
      'https://youtube.com/shorts/$id',
      'https://youtube.com/shorts/$id?si=xyz',
      'https://youtu.be/$id?si=abc',
      'https://m.youtube.com/watch?v=$id&list=RDx',
      'https://www.youtube.com/live/$id',
    ]) {
      expect(YoutubeResolver.videoId(Uri.parse(u)), id, reason: u);
    }
    expect(YoutubeResolver.videoId(Uri.parse('https://youtube.com/')), isNull);
  });
}
