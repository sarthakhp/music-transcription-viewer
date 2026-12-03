import 'package:flutter/material.dart';

/// Always-visible export progress: a labelled bar pinned over the viewer, so a
/// long export never looks frozen.
class ExportProgressBanner extends StatelessWidget {
  final String label;
  final double progress;

  const ExportProgressBanner({super.key, required this.label, required this.progress});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (progress * 100).round();
    return Material(
      color: scheme.surfaceContainerHigh,
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Exporting $label', style: const TextStyle(fontSize: 13)),
                ),
                Text('$percent%',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: progress > 0 ? progress : null, minHeight: 6),
          ],
        ),
      ),
    );
  }
}
