import 'stream_resolver.dart';
import 'newpipe_resolver.dart';
import 'youtube_resolver.dart';

/// Order matters: first to succeed wins. Add more resolvers here.
final quickPlayResolvers = ResolverChain([YoutubeResolver(), NewPipeResolver()]);
