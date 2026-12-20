import 'package:flutter/material.dart';

/// Round tonal icon button. Visual [size], always a 48dp hit area.
class AppIconButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final double size, iconSize;
  final Color background, foreground;
  final BoxBorder? border;
  final VoidCallback? onPressed;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.size = 40,
    this.iconSize = 22,
    this.border,
  });

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final hit = widget.size < 48 ? 48.0 : widget.size;
    return Semantics(
      button: true,
      label: widget.label,
      enabled: widget.onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onPressed,
        child: SizedBox(
          width: hit,
          height: hit,
          child: Center(
            child: AnimatedScale(
              scale: _down ? 0.94 : 1,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutBack,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: widget.background,
                  shape: BoxShape.circle,
                  border: widget.border,
                ),
                child: Icon(widget.icon,
                    size: widget.iconSize, color: widget.foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

