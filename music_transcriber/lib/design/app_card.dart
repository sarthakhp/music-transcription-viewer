import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Soft white rounded card on the off-white canvas.
class AppCard extends StatelessWidget {
  final Widget child;
  final BorderRadius radius;
  final EdgeInsetsGeometry padding;

  const AppCard({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(28)),
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 8),
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
            color: AppColors.of(context).card, borderRadius: radius),
        child: child,
      );
}

/// Related items stacked as one control panel: a 4dp gap instead of divider
/// lines, 28dp outer corners, 10dp where items touch.
class AppGroupCard extends StatelessWidget {
  final List<Widget> children;
  const AppGroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(28), inner = Radius.circular(10);
    final last = children.length - 1;
    return Column(children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: 4),
        AppCard(
          radius: BorderRadius.only(
            topLeft: i == 0 ? outer : inner,
            topRight: i == 0 ? outer : inner,
            bottomLeft: i == last ? outer : inner,
            bottomRight: i == last ? outer : inner,
          ),
          child: children[i],
        ),
      ],
    ]);
  }
}
