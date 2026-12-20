import 'package:flutter/material.dart';
import 'app_glass.dart';

/// Floating bottom pill bar in the thumb zone. Put it in a Stack above a
/// scrolling body (leave bottom padding in the body) so content slides under.
/// Children are usually AppIconButton or AppPill.
class AppFloatingBar extends StatelessWidget {
  final List<Widget> children;
  const AppFloatingBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: AppGlass(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: children,
        ),
      ),
    );
  }
}
