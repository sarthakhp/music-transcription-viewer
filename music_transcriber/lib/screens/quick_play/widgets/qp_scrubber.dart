import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_slider.dart';

/// Seek bar with the elapsed / total times underneath.
class QpScrubber extends StatefulWidget {
  final AudioPlayer player;
  const QpScrubber({super.key, required this.player});

  @override
  State<QpScrubber> createState() => _QpScrubberState();
}

class _QpScrubberState extends State<QpScrubber> {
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
    return StreamBuilder<Duration?>(
      stream: widget.player.durationStream,
      initialData: widget.player.duration,
      builder: (context, durSnap) {
        final dur = durSnap.data ?? Duration.zero;
        final max = dur.inMilliseconds.toDouble();
        return StreamBuilder<Duration>(
          stream: widget.player.positionStream,
          builder: (context, posSnap) {
            final pos = posSnap.data ?? Duration.zero;
            final ms = (_drag ?? pos.inMilliseconds.toDouble())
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
                  widget.player.seek(Duration(milliseconds: v.round()));
                  setState(() => _drag = null);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(children: [
                  Text(_fmt(Duration(milliseconds: ms.round())), style: style),
                  const Spacer(),
                  Text(_fmt(dur), style: style),
                ]),
              ),
            ]);
          },
        );
      },
    );
  }
}
