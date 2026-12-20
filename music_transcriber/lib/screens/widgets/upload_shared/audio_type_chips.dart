import 'package:flutter/material.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_pill.dart';
import '../../../models/audio_content_type.dart';

/// Song / Voice only / Music only: what the recording contains, which decides
/// how it is processed. A quiet helper line explains the current choice.
class AudioTypeChips extends StatelessWidget {
  final AudioContentType selected;
  final bool enabled;
  final ValueChanged<AudioContentType> onChanged;

  const AudioTypeChips({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, children: [
        for (final type in AudioContentType.values)
          AppPill(
            label: type.label,
            semanticLabel: type.label,
            active: selected == type,
            onTap: enabled ? () => onChanged(type) : null,
          ),
      ]),
      Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(selected.description,
            style: TextStyle(fontSize: 12.5, color: c.muted)),
      ),
    ]);
  }
}
