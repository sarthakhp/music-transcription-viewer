import 'package:flutter/material.dart';
import '../../design/app_colors.dart';
import '../../design/app_slider.dart';

/// Seek bar with elapsed / total times underneath. Engine-agnostic: gives the
/// chosen position back through [onSeek] when the thumb is released.
class PlayerScrubber extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  const PlayerScrubber({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  @override
  State<PlayerScrubber> createState() => _PlayerScrubberState();
}

class _PlayerScrubberState extends State<PlayerScrubber> {
  double? _drag; // ms while the thumb is held, so it doesn't jump

  static String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final style = TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: c.muted,
        fontFeatures: tabularFigures);
    final max = widget.duration.inMilliseconds.toDouble();
    final ms = (_drag ?? widget.position.inMilliseconds.toDouble())
        .clamp(0.0, max > 0 ? max : 1.0);
    return Column(children: [
      AppSlider(
        semanticLabel: 'Seek',
        min: 0,
        max: max > 0 ? max : 1,
        value: ms,
        trackHeight: 8,
        thumbHeight: 26,
        onChanged: (v) => setState(() => _drag = v),
        onChangeEnd: (v) {
          widget.onSeek(Duration(milliseconds: v.round()));
          setState(() => _drag = null);
        },
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          Text(_fmt(Duration(milliseconds: ms.round())), style: style),
          const Spacer(),
          Text(_fmt(widget.duration), style: style),
        ]),
      ),
    ]);
  }
}
