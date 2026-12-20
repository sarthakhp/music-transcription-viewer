import 'package:flutter/material.dart';
import '../../../design/app_segmented.dart';

enum UploadSource { file, record, link }

/// The File / Record / Link switch at the top of the upload form.
class SourceSelector extends StatelessWidget {
  final UploadSource selected;
  final bool enabled;
  final ValueChanged<UploadSource> onChanged;

  const SourceSelector({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AppSegmented<UploadSource>(
      segments: const [
        AppSegment(UploadSource.file, 'File', icon: Icons.audio_file_rounded),
        AppSegment(UploadSource.record, 'Record', icon: Icons.mic_rounded),
        AppSegment(UploadSource.link, 'Link', icon: Icons.link_rounded),
      ],
      selected: selected,
      onChanged: enabled ? onChanged : null,
    );
  }
}
