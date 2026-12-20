import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:audio_service/audio_service.dart' as svc;
import 'package:just_audio/just_audio.dart';
import '../../services/quick_play/quick_play_audio_handler.dart';
import '../../services/quick_play/quick_play_resolvers.dart';
import '../../services/quick_play/stream_resolver.dart';

/// Resolves a shared link, plays it, and holds pitch (semitones) and speed.
class QuickPlayController extends ChangeNotifier {
  final String link;
  final AudioPlayer player = AudioPlayer();

  ResolvedStream? stream;
  String? error;
  bool loading = true;
  QuickPlayAudioHandler? _handler;
  bool _disposed = false;
  int semitones = 0;
  double speed = 1.0;

  QuickPlayController(this.link) {
    load();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final uri = Uri.tryParse(link);
      if (uri == null) throw const ResolveException('Invalid link.');
      final s = await quickPlayResolvers.resolve(uri);
      stream = s;
      await player.setUrl(s.url.toString(), headers: s.headers);
      if (_disposed) return;
      await _applyPitchSpeed();
      await _startBackground(s);
      unawaited(player.play());
    } catch (e) {
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  // Background play is a bonus: if it can't start, playback still works.
  Future<void> _startBackground(ResolvedStream s) async {
    try {
      _handler = await QuickPlayAudioHandler.attach(
        player,
        svc.MediaItem(
          id: link,
          title: s.title,
          artist: s.author,
          duration: s.duration,
          artUri: s.thumbnailUrl == null ? null : Uri.parse(s.thumbnailUrl!),
        ),
      );
    } catch (_) {}
  }

  Future<void> setSemitones(int v) async {
    semitones = v.clamp(-12, 12);
    notifyListeners();
    await _applyPitchSpeed();
  }

  static const minSpeed = 0.5, maxSpeed = 1.5, speedStep = 0.05;

  Future<void> setSpeed(double v) async {
    speed = double.parse(v.clamp(minSpeed, maxSpeed).toStringAsFixed(2));
    notifyListeners();
    await _applyPitchSpeed();
  }

  Future<void> seekBy(Duration delta) async {
    final dur = player.duration ?? Duration.zero;
    var target = player.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (dur > Duration.zero && target > dur) target = dur;
    await player.seek(target);
  }

  // Pitch is a ratio; speed is independent (just_audio keeps them separate).
  Future<void> _applyPitchSpeed() async {
    await player.setPitch(_ratio(semitones));
    await player.setSpeed(speed);
  }

  static double _ratio(int semitones) => pow(2, semitones / 12.0).toDouble();

  @override
  void dispose() {
    _disposed = true;
    _handler?.detach(player);
    player.dispose();
    super.dispose();
  }
}
