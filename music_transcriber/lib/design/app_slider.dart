import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

/// Pill-handle slider. With [anchor] set, the fill grows outward from that
/// value (so pitch fills from 0, not from the far left).
class AppSlider extends StatefulWidget {
  final double value, min, max;
  final int? divisions;
  final double? anchor;
  final double trackHeight, thumbHeight;
  final bool showStops;
  final String semanticLabel;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  const AppSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.semanticLabel,
    this.onChangeEnd,
    this.divisions,
    this.anchor,
    this.trackHeight = 12,
    this.thumbHeight = 28,
    this.showStops = false,
  });

  @override
  State<AppSlider> createState() => _AppSliderState();
}

class _AppSliderState extends State<AppSlider> {
  static const _pad = 4.0;
  bool _pressed = false;
  double? _last;

  double _fromDx(double dx) {
    final w = (context.size?.width ?? 1) - 2 * _pad;
    final f = ((dx - _pad) / w).clamp(0.0, 1.0);
    var v = widget.min + f * (widget.max - widget.min);
    final d = widget.divisions;
    if (d != null) {
      final step = (widget.max - widget.min) / d;
      v = widget.min + ((v - widget.min) / step).round() * step;
    }
    return v.clamp(widget.min, widget.max);
  }

  void _update(double dx) {
    final v = _fromDx(dx);
    if (v == _last) return;
    if (widget.divisions != null) HapticFeedback.selectionClick();
    _last = v;
    widget.onChanged(v);
  }

  void _release() {
    if (_pressed) setState(() => _pressed = false);
    if (_last != null) widget.onChangeEnd?.call(_last!);
    _last = null;
  }

  double get _step => widget.divisions != null
      ? (widget.max - widget.min) / widget.divisions!
      : (widget.max - widget.min) / 20;

  void _nudge(int dir) =>
      widget.onChanged((widget.value + dir * _step).clamp(widget.min, widget.max));

  String _spoken(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      slider: true,
      label: widget.semanticLabel,
      value: _spoken(widget.value),
      increasedValue: _spoken((widget.value + _step).clamp(widget.min, widget.max)),
      decreasedValue: _spoken((widget.value - _step).clamp(widget.min, widget.max)),
      onIncrease: () => _nudge(1),
      onDecrease: () => _nudge(-1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) {
          setState(() => _pressed = true);
          _update(d.localPosition.dx);
        },
        onTapUp: (_) => _release(),
        onTapCancel: _release,
        onHorizontalDragStart: (_) => setState(() => _pressed = true),
        onHorizontalDragUpdate: (d) => _update(d.localPosition.dx),
        onHorizontalDragEnd: (_) => _release(),
        onHorizontalDragCancel: _release,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _pressed ? 1 : 0),
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          builder: (context, t, _) => SizedBox(
            height: 48,
            width: double.infinity,
            child: CustomPaint(
              painter: _AppSliderPainter(
                colors: c,
                frac: (widget.value - widget.min) / (widget.max - widget.min),
                anchorFrac: widget.anchor == null
                    ? 0
                    : (widget.anchor! - widget.min) / (widget.max - widget.min),
                hasAnchor: widget.anchor != null,
                trackH: widget.trackHeight,
                thumbW: 6 - 2 * t,
                thumbH: widget.thumbHeight + 4 * t,
                stops: widget.showStops ? widget.divisions : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppSliderPainter extends CustomPainter {
  final AppColors colors;
  final double frac, anchorFrac, trackH, thumbW, thumbH;
  final bool hasAnchor;
  final int? stops;

  _AppSliderPainter({
    required this.colors,
    required this.frac,
    required this.anchorFrac,
    required this.hasAnchor,
    required this.trackH,
    required this.thumbW,
    required this.thumbH,
    required this.stops,
  });

  static const _pad = 4.0;
  static const _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final span = size.width - 2 * _pad;
    final tx = _pad + frac.clamp(0.0, 1.0) * span;
    final ax = _pad + (hasAnchor ? anchorFrac : 0) * span;
    final r = Radius.circular(trackH / 2);
    RRect seg(double l, double rt) => RRect.fromLTRBR(
        l, cy - trackH / 2, rt < l ? l : rt, cy + trackH / 2, r);

    final inactive = Paint()..color = colors.track;
    final active = Paint()..color = colors.accent;

    canvas.drawRRect(seg(0, tx - _gap), inactive);
    canvas.drawRRect(seg(tx + _gap, size.width), inactive);

    if (tx - ax > _gap) {
      canvas.drawRRect(seg(ax, tx - _gap), active);
    } else if (ax - tx > _gap) {
      canvas.drawRRect(seg(tx + _gap, ax), active);
    }

    if (stops != null && stops! > 0) {
      final dot = Paint()..color = colors.muted.withValues(alpha: 0.2);
      for (var i = 0; i <= stops!; i++) {
        final x = _pad + span * i / stops!;
        if ((x - tx).abs() > _gap + 3) canvas.drawCircle(Offset(x, cy), 1.5, dot);
      }
    }
    if (hasAnchor) {
      final tick = Paint()..color = colors.text.withValues(alpha: 0.35);
      canvas.drawRRect(
          RRect.fromLTRBR(ax - 1, cy - 4, ax + 1, cy + 4, const Radius.circular(1)),
          tick);
    }

    canvas.drawRRect(
      RRect.fromLTRBR(tx - thumbW / 2, cy - thumbH / 2, tx + thumbW / 2,
          cy + thumbH / 2, Radius.circular(thumbW / 2)),
      active,
    );
  }

  @override
  bool shouldRepaint(_AppSliderPainter o) =>
      o.frac != frac ||
      o.thumbW != thumbW ||
      o.thumbH != thumbH ||
      o.colors != colors ||
      o.anchorFrac != anchorFrac;
}
