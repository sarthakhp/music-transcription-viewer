import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../design/app_card.dart';
import '../../design/app_colors.dart';
import '../../design/app_hero_button.dart';
import '../../design/app_icon_button.dart';
import '../../design/app_pill.dart';
import '../../design/app_slider.dart';
import 'player_artwork.dart';
import 'player_control_card.dart';
import 'player_scrubber.dart';

/// The one player screen body shared by Quick play (links) and Practice mode
/// (files): artwork or video, title, seek bar, transport, then pitch and speed.
/// It knows nothing about the audio engine: values go in, callbacks come out.
class PitchPlayerView extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? artworkUrl;

  /// Shown instead of the artwork (e.g. a video view).
  final Widget? media;

  final Duration position;
  final Duration duration;
  final bool playing;
  final bool busy;
  final int semitones;
  final double speed;
  final double minSpeed;
  final double maxSpeed;
  final double speedStep;
  final List<double> speedPresets;

  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<int> onSemitones;
  final ValueChanged<double> onSpeed;

  /// Extra actions under the controls (e.g. Download MP3, Choose another file).
  final Widget? footer;

  const PitchPlayerView({
    super.key,
    required this.title,
    required this.position,
    required this.duration,
    required this.playing,
    required this.semitones,
    required this.speed,
    required this.onPlayPause,
    required this.onSeek,
    required this.onSemitones,
    required this.onSpeed,
    this.subtitle,
    this.artworkUrl,
    this.media,
    this.busy = false,
    this.minSpeed = 0.5,
    this.maxSpeed = 1.5,
    this.speedStep = 0.05,
    this.speedPresets = const [0.75, 1.0, 1.25, 1.5],
    this.footer,
  });

  static double _round(double v) => double.parse(v.toStringAsFixed(2));

  void _setSpeed(double v) => onSpeed(_round(v.clamp(minSpeed, maxSpeed)));

  void _seekBy(Duration delta) {
    var t = position + delta;
    if (t < Duration.zero) t = Duration.zero;
    if (duration > Duration.zero && t > duration) t = duration;
    onSeek(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return LayoutBuilder(builder: (context, box) {
      final art = math.min(240.0, math.max(150.0, box.maxHeight * 0.26));
      return CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              const Spacer(flex: 2),
              media ?? PlayerArtwork(imageUrl: artworkUrl, size: art),
              const SizedBox(height: 24),
              Text(title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 21,
                      height: 26 / 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: c.text)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: c.muted)),
              ],
              const Spacer(flex: 2),
              PlayerScrubber(
                  position: position, duration: duration, onSeek: onSeek),
              const SizedBox(height: 8),
              _transport(c),
              const Spacer(flex: 1),
              AppGroupCard(children: [_pitchCard(), _speedCard()]),
              if (footer != null) ...[
                const SizedBox(height: 16),
                footer!,
              ],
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
          onPressed: () => _seekBy(const Duration(seconds: -10))),
      gap,
      AppHeroButton(
        active: playing,
        busy: busy,
        inactiveIcon: Icons.play_arrow_rounded,
        activeIcon: Icons.pause_rounded,
        inactiveLabel: 'Play',
        activeLabel: 'Pause',
        onPressed: onPlayPause,
      ),
      gap,
      AppIconButton(
          icon: Icons.forward_10_rounded,
          label: 'Seek forward 10 seconds',
          size: 56,
          iconSize: 28,
          background: c.seekBtn,
          foreground: c.seekBtnIcon,
          onPressed: () => _seekBy(const Duration(seconds: 10))),
    ]);
  }

  Widget _pitchCard() {
    final n = semitones;
    return PlayerControlCard(
      label: 'Pitch',
      value: n > 0 ? '+$n' : '$n',
      unit: n.abs() == 1 ? 'step' : 'steps',
      changed: n != 0,
      resetLabel: 'Reset pitch',
      minusLabel: 'Decrease pitch',
      plusLabel: 'Increase pitch',
      onReset: () => onSemitones(0),
      onMinus: () => onSemitones((n - 1).clamp(-12, 12)),
      onPlus: () => onSemitones((n + 1).clamp(-12, 12)),
      slider: AppSlider(
        semanticLabel: 'Pitch',
        min: -12,
        max: 12,
        divisions: 24,
        anchor: 0,
        showStops: true,
        value: n.toDouble(),
        onChanged: (v) => onSemitones(v.round()),
      ),
    );
  }

  Widget _speedCard() {
    final sp = speed;
    return PlayerControlCard(
      label: 'Speed',
      value: '${sp.toStringAsFixed(2)}×',
      unit: '',
      changed: (sp - 1).abs() > 0.001,
      resetLabel: 'Reset speed',
      minusLabel: 'Decrease speed',
      plusLabel: 'Increase speed',
      onReset: () => _setSpeed(1),
      onMinus: () => _setSpeed(sp - speedStep),
      onPlus: () => _setSpeed(sp + speedStep),
      slider: AppSlider(
        semanticLabel: 'Speed',
        min: minSpeed,
        max: maxSpeed,
        divisions: ((maxSpeed - minSpeed) / speedStep).round(),
        anchor: 1,
        value: sp.clamp(minSpeed, maxSpeed),
        onChanged: _setSpeed,
      ),
      footer: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          children: [
            for (final p in speedPresets)
              AppPill(
                label: '${p.toStringAsFixed(p == p.roundToDouble() ? 1 : 2)}×',
                semanticLabel: 'Speed ${p}x',
                active: (sp - p).abs() < 0.001,
                onTap: () => _setSpeed(p),
              ),
          ],
        ),
      ),
    );
  }
}
