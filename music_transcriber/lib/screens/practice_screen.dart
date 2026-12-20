import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../utils/web_file_picker.dart';
import '../services/audio_export_service.dart';
import '../services/platform_audio_player.dart';
import '../services/platform_audio_player.dart'
    if (dart.library.io) '../services/platform_audio_player_native.dart'
    if (dart.library.js_interop) '../services/platform_audio_player_web.dart'
    as platform;
import '../utils/download_helper.dart';
import '../design/app_colors.dart';
import '../design/app_pill.dart';
import '../design/app_top_bar.dart';
import 'pitch_player/pitch_player_view.dart';
import 'widgets/upload_shared/source_tiles.dart';

/// Fully client-side practice tool: upload any audio or video file, play it
/// back with pitch transpose + speed control, and export the modified audio
/// — no backend, no transcription. Deliberately independent of [AppState],
/// which is shaped around the transcription job model this screen doesn't use.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  Uint8List? _fileBytes;
  String? _fileName;

  PlatformAudioPlayer? _player;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<bool>? _playingSub;

  Duration _position = Duration.zero;
  Duration? _duration;
  bool _isPlaying = false;

  bool _isLoadingFile = false;
  bool _isExporting = false;
  double _exportProgress = 0;
  String? _error;

  int _semitones = 0;
  double _speed = 1.0;

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    const accept =
        'audio/mpeg,audio/wav,audio/ogg,audio/mp4,audio/flac,audio/webm,'
        'audio/aac,video/mp4,video/quicktime,video/x-matroska,video/x-msvideo,'
        '.mp3,.wav,.ogg,.m4a,.flac,.webm,.aac,.mp4,.m4v,.mov,.mkv,.avi';
    final result = await pickFileWeb(accept: accept);
    if (result == null) return;
    final bytes = result.bytes;
    final name = result.name;

    setState(() {
      _error = null;
      _isLoadingFile = true;
      _fileBytes = bytes;
      _fileName = name;
      _semitones = 0;
      _speed = 1.0;
      _position = Duration.zero;
      _duration = null;
    });

    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _playingSub?.cancel();
    await _player?.dispose();

    final player = platform.createPlatformAudioPlayer();
    _positionSub = player.positionStream.listen((p) => setState(() => _position = p));
    _durationSub = player.durationStream.listen((d) => setState(() => _duration = d));
    _playingSub = player.playingStream.listen((p) => setState(() => _isPlaying = p));

    try {
      await player.load(bytes, _mimeTypeFor(name));
      _player = player;
    } catch (e, st) {
      debugPrint('[Practice] load failed for "$name": $e\n$st');
      setState(() => _error = 'Could not load "$name" — is it a valid audio or video file?');
    } finally {
      if (mounted) setState(() => _isLoadingFile = false);
    }
  }

  Future<void> _togglePlay() async {
    final player = _player;
    if (player == null) return;
    if (_isPlaying) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> _seek(Duration position) async {
    await _player?.seek(position);
  }

  void _onTransposeChanged(int semitones) {
    setState(() => _semitones = semitones);
    _player?.setPitchSemitones(semitones);
  }

  Future<void> _onSpeedChanged(double speed) async {
    setState(() => _speed = speed);
    await _player?.setSpeed(speed);
  }

  Future<void> _download() async {
    final bytes = _fileBytes;
    final name = _fileName;
    if (bytes == null || name == null) return;

    setState(() {
      _isExporting = true;
      _exportProgress = 0;
      _error = null;
    });
    try {
      final mp3Bytes = await AudioExportService.exportMp3(
        bytes,
        semitones: _semitones,
        speed: _speed,
        onProgress: (fraction) {
          if (mounted) setState(() => _exportProgress = fraction);
        },
      );
      downloadBytes(mp3Bytes, _exportFilename(name), 'audio/mpeg');
    } catch (e) {
      setState(() => _error = 'Export failed: $e');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  String _exportFilename(String sourceName) {
    final dot = sourceName.lastIndexOf('.');
    final baseName = dot == -1 ? sourceName : sourceName.substring(0, dot);
    final suffix = StringBuffer();
    if (_semitones != 0) {
      suffix.write(_semitones > 0 ? '_+${_semitones}st' : '_${_semitones}st');
    }
    if (_speed != 1.0) {
      suffix.write('_${_speed}x');
    }
    return '$baseName$suffix.mp3';
  }

  String _mimeTypeFor(String fileName) {
    final ext = fileName.toLowerCase().split('.').last;
    switch (ext) {
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
        return 'audio/ogg';
      case 'm4a':
        return 'audio/mp4';
      case 'flac':
        return 'audio/flac';
      case 'webm':
        return 'audio/webm';
      case 'aac':
        return 'audio/aac';
      // Video containers: an <audio>/<video>-backed player can decode and
      // play just the audio track, so these work for practice too as long
      // as the mime type actually matches the container.
      case 'mp4':
      case 'm4v':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'mkv':
        return 'video/x-matroska';
      case 'avi':
        return 'video/x-msvideo';
      default:
        return 'audio/mpeg';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(children: [
          AppTopBar(
              title: 'Practice mode',
              onBack: () => Navigator.of(context).maybePop()),
          Expanded(
            child: _player == null ? _buildUpload(context) : _buildPlayer(context),
          ),
        ]),
      ),
    );
  }

  Widget _buildUpload(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
              'Pick any audio or video file to change its key or speed. '
              'Nothing is uploaded and no transcription is needed.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.4, color: c.muted),
            ),
            const SizedBox(height: 20),
            PickArea(
              icon: Icons.upload_file_rounded,
              label: _isLoadingFile ? 'Loading...' : 'Choose an audio or video file',
              hint: 'Tap to browse',
              enabled: !_isLoadingFile,
              onTap: _pickFile,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _buildPlayer(BuildContext context) {
    final c = AppColors.of(context);
    final viewType = _player?.videoViewType;
    return PitchPlayerView(
      title: _fileName ?? '',
      media: viewType == null
          ? null
          : AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: HtmlElementView(viewType: viewType),
              ),
            ),
      position: _position,
      duration: _duration ?? Duration.zero,
      playing: _isPlaying,
      semitones: _semitones,
      speed: _speed,
      minSpeed: 0.1,
      maxSpeed: 2.0,
      speedPresets: const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0],
      onPlayPause: _togglePlay,
      onSeek: _seek,
      onSemitones: _onTransposeChanged,
      onSpeed: _onSpeedChanged,
      footer: Column(children: [
        FilledButton.icon(
          onPressed: _isExporting ? null : _download,
          icon: _isExporting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.download_rounded),
          label: Text(_isExporting
              ? 'Exporting ${(_exportProgress * 100).round()}%'
              : 'Download MP3'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            backgroundColor: c.accent,
            foregroundColor: c.onAccent,
          ),
        ),
        if (_isExporting) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(minHeight: 8, value: _exportProgress),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 8),
        AppPill(
          label: 'Choose a different file',
          icon: Icons.folder_open_rounded,
          semanticLabel: 'Choose a different file',
          active: true,
          onTap: _isLoadingFile ? null : _pickFile,
        ),
      ]),
    );
  }
}
