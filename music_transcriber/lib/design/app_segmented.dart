import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppSegment<T> {
  final T value;
  final String label;
  final IconData? icon;
  const AppSegment(this.value, this.label, {this.icon});
}

/// Soft pill selector with a smoothly sliding active pill (File / Record / Link).
/// Equal-width segments; heights grow with larger text.
class AppSegmented<T> extends StatelessWidget {
  final List<AppSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final n = segments.length;
    final index = segments.indexWhereValue(selected);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: c.surface, borderRadius: BorderRadius.circular(28)),
      child: Stack(children: [
        if (index >= 0)
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              alignment: Alignment(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Row(children: [
          for (final s in segments)
            Expanded(
              child: Semantics(
                button: true,
                selected: s.value == selected,
                label: s.label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChanged == null ? null : () => onChanged!(s.value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: s.value == selected ? c.accent : c.muted,
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (s.icon != null) ...[
                            Icon(s.icon,
                                size: 18,
                                color:
                                    s.value == selected ? c.accent : c.muted),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                              child: Text(s.label,
                                  maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

extension on List<AppSegment<dynamic>> {
  int indexWhereValue(Object? v) => indexWhere((s) => s.value == v);
}
