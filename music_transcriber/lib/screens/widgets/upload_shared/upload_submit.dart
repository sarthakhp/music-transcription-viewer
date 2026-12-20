import 'package:flutter/material.dart';
import '../../../design/app_colors.dart';
import 'source_selector.dart';

/// The send button and, while uploading, a progress bar. A link has no file
/// upload, so its bar just spins instead of filling.
class UploadSubmit extends StatelessWidget {
  final UploadSource source;
  final bool enabled;
  final double? fraction;
  final VoidCallback onPressed;

  const UploadSubmit({
    super.key,
    required this.source,
    required this.enabled,
    required this.fraction,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isLink = source == UploadSource.link;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton.icon(
        onPressed: enabled ? onPressed : null,
        icon: Icon(isLink ? Icons.link_rounded : Icons.cloud_upload_rounded),
        label: const Text('Transcribe'),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.surface,
          disabledForegroundColor: c.muted.withValues(alpha: 0.7),
        ),
      ),
      if (fraction != null) ...[
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
              minHeight: 8, value: isLink ? null : fraction),
        ),
      ],
    ]);
  }
}
