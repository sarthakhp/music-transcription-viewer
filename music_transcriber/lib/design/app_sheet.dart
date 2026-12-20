import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Rounded bottom sheet for quick extra options. Slides up softly and leaves
/// the previous screen visible behind. Solid surface (no glass) so text is
/// easy to read. Grows with content and larger text, and scrolls if needed.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final c = AppColors.of(context);
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        builder: (context, scroll) => Container(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, 16 + MediaQuery.paddingOf(context).bottom),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                      color: c.track, borderRadius: BorderRadius.circular(3)),
                ),
              ),
              const SizedBox(height: 16),
              Text(title,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: c.text)),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      );
    },
  );
}
