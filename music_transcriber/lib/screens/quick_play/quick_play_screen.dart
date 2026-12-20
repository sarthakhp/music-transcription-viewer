import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import '../../design/app_colors.dart';
import '../../design/app_top_bar.dart';
import '../pitch_player/pitch_player_view.dart';
import 'quick_play_controller.dart';

/// Opened by sharing a YouTube link to the app: plays it with pitch/speed.
class QuickPlayScreen extends StatefulWidget {
  final String link;
  const QuickPlayScreen({super.key, required this.link});

  @override
  State<QuickPlayScreen> createState() => _QuickPlayScreenState();
}

class _QuickPlayScreenState extends State<QuickPlayScreen> {
  late final QuickPlayController _c = QuickPlayController(widget.link)
    ..addListener(_rebuild);

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _c.removeListener(_rebuild);
    _c.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Column(children: [
            AppTopBar(title: 'Quick play', onBack: _close),
            Expanded(child: _content(c)),
          ]),
        ),
      ),
    );
  }

  Widget _content(AppColors c) {
    if (_c.loading) return const Center(child: CircularProgressIndicator());
    if (_c.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_c.error!,
                textAlign: TextAlign.center, style: TextStyle(color: c.text)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _c.load, child: const Text('Retry')),
          ]),
        ),
      );
    }
    final s = _c.stream!;
    final p = _c.player;
    // Three streams feed one view; a nested builder per stream keeps it simple.
    return StreamBuilder<PlayerState>(
      stream: p.playerStateStream,
      builder: (context, st) => StreamBuilder<Duration?>(
        stream: p.durationStream,
        initialData: p.duration,
        builder: (context, dur) => StreamBuilder<Duration>(
          stream: p.positionStream,
          builder: (context, pos) {
            final state = st.data;
            return PitchPlayerView(
              title: s.title,
              subtitle: s.author,
              artworkUrl: s.thumbnailUrl,
              position: pos.data ?? Duration.zero,
              duration: dur.data ?? Duration.zero,
              playing: state?.playing ?? false,
              busy: state?.processingState == ProcessingState.loading ||
                  state?.processingState == ProcessingState.buffering,
              semitones: _c.semitones,
              speed: _c.speed,
              minSpeed: QuickPlayController.minSpeed,
              maxSpeed: QuickPlayController.maxSpeed,
              speedStep: QuickPlayController.speedStep,
              onPlayPause: (state?.playing ?? false) ? p.pause : p.play,
              onSeek: p.seek,
              onSemitones: _c.setSemitones,
              onSpeed: _c.setSpeed,
            );
          },
        ),
      ),
    );
  }
}
