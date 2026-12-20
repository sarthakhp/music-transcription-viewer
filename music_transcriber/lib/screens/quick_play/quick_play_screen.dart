import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'quick_play_controller.dart';
import 'widgets/qp_artwork.dart';
import '../../design/app_card.dart';
import '../../design/app_colors.dart';
import '../../design/app_hero_button.dart';
import '../../design/app_icon_button.dart';
import '../../design/app_pill.dart';
import '../../design/app_slider.dart';
import '../../design/app_top_bar.dart';
import 'widgets/qp_control_card.dart';
import 'widgets/qp_scrubber.dart';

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
    return LayoutBuilder(builder: (context, box) {
      final art = math.min(240.0, math.max(150.0, box.maxHeight * 0.26));
      return CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              const Spacer(flex: 2),
              QpArtwork(imageUrl: s.thumbnailUrl, size: art),
              const SizedBox(height: 24),
              Text(s.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 21,
                      height: 26 / 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: c.text)),
              if (s.author != null) ...[
                const SizedBox(height: 4),
                Text(s.author!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: c.muted)),
              ],
              const Spacer(flex: 2),
              QpScrubber(player: _c.player),
              const SizedBox(height: 8),
              _transport(c),
              const Spacer(flex: 1),
              AppGroupCard(children: [_pitchCard(), _speedCard(c)]),
              const SizedBox(height: 16),
            ]),
          ),
        ),
      ]);
    });
  }

  Widget _transport(AppColors c) {
    const gap = SizedBox(width: 20);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      AppIconButton(
          icon: Icons.replay_10_rounded,
          label: 'Seek back 10 seconds',
          size: 56,
          iconSize: 28,
          background: c.seekBtn,
          foreground: c.seekBtnIcon,
          onPressed: () => _c.seekBy(const Duration(seconds: -10))),
      gap,
      _playButton(),
      gap,
      AppIconButton(
          icon: Icons.forward_10_rounded,
          label: 'Seek forward 10 seconds',
          size: 56,
          iconSize: 28,
          background: c.seekBtn,
          foreground: c.seekBtnIcon,
          onPressed: () => _c.seekBy(const Duration(seconds: 10))),
    ]);
  }

  Widget _playButton() => StreamBuilder<PlayerState>(
        stream: _c.player.playerStateStream,
        builder: (context, snap) {
          final st = snap.data;
          final playing = st?.playing ?? false;
          return AppHeroButton(
            active: playing,
            busy: st?.processingState == ProcessingState.loading ||
                st?.processingState == ProcessingState.buffering,
            inactiveIcon: Icons.play_arrow_rounded,
            activeIcon: Icons.pause_rounded,
            inactiveLabel: 'Play',
            activeLabel: 'Pause',
            onPressed: playing ? _c.player.pause : _c.player.play,
          );
        },
      );

  Widget _pitchCard() {
    final n = _c.semitones;
    return QpControlCard(
      label: 'Pitch',
      value: n > 0 ? '+$n' : '$n',
      unit: n.abs() == 1 ? 'step' : 'steps',
      changed: n != 0,
      resetLabel: 'Reset pitch',
      minusLabel: 'Decrease pitch',
      plusLabel: 'Increase pitch',
      onReset: () => _c.setSemitones(0),
      onMinus: () => _c.setSemitones(n - 1),
      onPlus: () => _c.setSemitones(n + 1),
      slider: AppSlider(
        semanticLabel: 'Pitch',
        min: -12,
        max: 12,
        divisions: 24,
        anchor: 0,
        showStops: true,
        value: n.toDouble(),
        onChanged: (v) => _c.setSemitones(v.round()),
      ),
    );
  }

  Widget _speedCard(AppColors c) {
    final sp = _c.speed;
    const presets = [0.75, 1.0, 1.25, 1.5];
    return QpControlCard(
      label: 'Speed',
      value: '${sp.toStringAsFixed(2)}×',
      unit: '',
      changed: (sp - 1).abs() > 0.001,
      resetLabel: 'Reset speed',
      minusLabel: 'Decrease speed',
      plusLabel: 'Increase speed',
      onReset: () => _c.setSpeed(1),
      onMinus: () => _c.setSpeed(sp - QuickPlayController.speedStep),
      onPlus: () => _c.setSpeed(sp + QuickPlayController.speedStep),
      slider: AppSlider(
        semanticLabel: 'Speed',
        min: QuickPlayController.minSpeed,
        max: QuickPlayController.maxSpeed,
        divisions: 20,
        anchor: 1,
        value: sp,
        onChanged: _c.setSpeed,
      ),
      footer: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final p in presets)
              AppPill(
                label: '${p.toStringAsFixed(p == 1.0 ? 1 : 2)}×',
                semanticLabel: 'Speed ${p}x',
                active: (sp - p).abs() < 0.001,
                onTap: () => _c.setSpeed(p),
              ),
          ],
        ),
      ),
    );
  }
}
