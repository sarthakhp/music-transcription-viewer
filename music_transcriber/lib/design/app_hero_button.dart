import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Chunky accent action button. A circle when off, springs to a rounded
/// square when [active] (e.g. Play -> Pause). Squishes on tap.
class AppHeroButton extends StatefulWidget {
  final bool active, busy;
  final IconData inactiveIcon, activeIcon;
  final String inactiveLabel, activeLabel;
  final VoidCallback onPressed;

  const AppHeroButton({
    super.key,
    required this.active,
    required this.inactiveIcon,
    required this.activeIcon,
    required this.inactiveLabel,
    required this.activeLabel,
    required this.onPressed,
    this.busy = false,
  });

  @override
  State<AppHeroButton> createState() => _AppHeroButtonState();
}

class _AppHeroButtonState extends State<AppHeroButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final playing = widget.active;
    return Semantics(
      button: true,
      label: playing ? widget.activeLabel : widget.inactiveLabel,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutBack,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: playing ? 24 : 44),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            builder: (context, radius, child) => Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: BorderRadius.circular(radius.clamp(0, 44)),
                boxShadow: [
                  BoxShadow(
                    color: c.accent.withValues(alpha: 0.30),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: child,
            ),
            child: Center(
              child: widget.busy && !playing
                  ? SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                          strokeWidth: 3, color: c.onAccent),
                    )
                  : Icon(playing ? widget.activeIcon : widget.inactiveIcon,
                      size: 38, color: c.onAccent),
            ),
          ),
        ),
      ),
    );
  }
}
