import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Heading sitting directly on the canvas, with an optional quiet count pill.
class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? count;
  const AppSectionHeader({super.key, required this.title, this.count});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Row(children: [
        Expanded(
          child: Text(title,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: c.text)),
        ),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
                color: c.surface, borderRadius: BorderRadius.circular(16)),
            child: Text(count!,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.muted,
                    fontFeatures: tabularFigures)),
          ),
      ]),
    );
  }
}
