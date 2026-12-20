import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Small pill chip (Reset, speed presets).
class AppPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool active;
  final String semanticLabel;
  final VoidCallback? onTap;

  const AppPill({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.active,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = active ? c.onSoft : c.muted;
    return Semantics(
      button: true,
      label: semanticLabel,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: AnimatedOpacity(
              opacity: onTap == null ? 0.35 : 1,
              duration: const Duration(milliseconds: 200),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                constraints: const BoxConstraints(minHeight: 30),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: active ? c.soft : c.surface,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[
                    Icon(icon, size: 14, color: fg),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: fg)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
