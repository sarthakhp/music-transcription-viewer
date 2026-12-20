import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../services/quick_play/quick_play_resolvers.dart';
import '../../services/quick_play/stream_resolver.dart';

/// Resolves a shared link, plays it, and holds pitch (semitones) and speed.
class QuickPlayController extends ChangeNotifier {
  final String link;
  final AudioPlayer player = AudioPlayer();

  ResolvedStream? stream;
  String? error;
  bool loading = true;
  int semitones = 0;
  double speed = 1.0;

  QuickPlayController(this.link) {
    load();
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
      await _applyPitchSpeed();
      unawaited(player.play());
    } catch (e) {
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> setSemitones(int v) async {
    semitones = v.clamp(-12, 12);
    notifyListeners();
    await _applyPitchSpeed();
  }

  Future<void> setSpeed(double v) async {
    speed = v;
    notifyListeners();
    await _applyPitchSpeed();
  }

  // Pitch is a ratio; speed is independent (just_audio keeps them separate).
  Future<void> _applyPitchSpeed() async {
    await player.setPitch(_ratio(semitones));
    await player.setSpeed(speed);
  }

  static double _ratio(int semitones) => pow(2, semitones / 12.0).toDouble();

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }
}
