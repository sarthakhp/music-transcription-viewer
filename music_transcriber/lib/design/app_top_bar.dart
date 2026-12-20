import 'package:flutter/material.dart';
import 'app_colors.dart';

import 'app_icon_button.dart';

/// Floating header: no strip, no border. Round back button + quiet title.
class AppTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  const AppTopBar({super.key, required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Stack(alignment: Alignment.center, children: [
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppIconButton(
              icon: Icons.arrow_back_rounded,
              label: 'Back',
              size: 44,
              background: c.card,
              foreground: c.text,
              border: Border.all(color: c.border),
              onPressed: onBack,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 72),
          child: Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: c.muted)),
        ),
      ]),
    );
  }
}
