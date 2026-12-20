import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Subtle frosted surface. ONLY for floating navigation and overlay controls,
/// never for content cards or text areas. Never nest one inside another.
/// The tint is mostly opaque so text stays crisp over any image.
class AppGlass extends StatelessWidget {
  final Widget child;
  final BorderRadius radius;
  final EdgeInsetsGeometry padding;

  const AppGlass({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(32)),
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: c.card.withValues(alpha: 0.86),
              borderRadius: radius,
              border: Border.all(color: c.border.withValues(alpha: 0.7)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
