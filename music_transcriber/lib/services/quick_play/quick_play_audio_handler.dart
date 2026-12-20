import 'dart:async';
import 'package:audio_service/audio_service.dart' as svc;
import 'package:just_audio/just_audio.dart';

/// Shows lock-screen / notification controls for the Quick play player and
/// keeps it alive in a foreground service when the app is closed or the
/// screen is off. Wraps only this one player, so the app's other players
/// are untouched.
class QuickPlayAudioHandler extends svc.BaseAudioHandler with svc.SeekHandler {
  static QuickPlayAudioHandler? _instance;

  AudioPlayer? _player;
  final List<StreamSubscription<void>> _subs = [];

  QuickPlayAudioHandler._();

  /// AudioService.init may only run once per process, so keep one handler and
  /// point it at each new player.
  static Future<QuickPlayAudioHandler> attach(
      AudioPlayer player, svc.MediaItem item) async {
    final handler = _instance ??= await svc.AudioService.init(
      builder: QuickPlayAudioHandler._,
      config: const svc.AudioServiceConfig(
        androidNotificationChannelId: 'music_transcriber.quick_play',
        androidNotificationChannelName: 'Quick play',
        androidStopForegroundOnPause: false,
      ),
    );
    handler._use(player);
    handler.mediaItem.add(item);
    return handler;
  }

  void _use(AudioPlayer player) {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _player = player;
    _subs
      ..add(player.playbackEventStream.listen((_) => _publish()))
      ..add(player.playingStream.listen((_) => _publish()))
      ..add(player.processingStateStream.listen((_) => _publish()));
    _publish();
  }

  /// Call when the player is going away.
  void detach(AudioPlayer player) {
    if (_player != player) return;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _player = null;
    stop();
  }

  void _publish() {
    final player = _player;
    if (player == null) return;
    final playing = player.playing;
    playbackState.add(svc.PlaybackState(
      controls: [
        svc.MediaControl.rewind,
        playing ? svc.MediaControl.pause : svc.MediaControl.play,
        svc.MediaControl.fastForward,
        svc.MediaControl.stop,
      ],
      systemActions: const {svc.MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: svc.AudioProcessingState.idle,
        ProcessingState.loading: svc.AudioProcessingState.loading,
        ProcessingState.buffering: svc.AudioProcessingState.buffering,
        ProcessingState.ready: svc.AudioProcessingState.ready,
        ProcessingState.completed: svc.AudioProcessingState.completed,
      }[player.processingState]!,
      playing: playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
    ));
  }

  @override
  Future<void> play() async => _player?.play();
  @override
  Future<void> pause() async => _player?.pause();
  @override
  Future<void> seek(Duration position) async => _player?.seek(position);
  @override
  Future<void> rewind() async => _player?.seek(
      _player!.position - const Duration(seconds: 10));
  @override
  Future<void> fastForward() async => _player?.seek(
      _player!.position + const Duration(seconds: 10));

  @override
  Future<void> stop() async {
    await _player?.pause();
    await super.stop();
  }
}
