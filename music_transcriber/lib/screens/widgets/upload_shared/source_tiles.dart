import 'package:flutter/material.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_icon_button.dart';
import 'source_selector.dart';

/// The three ways to start: pick a file, record, paste a link.
class SourceTiles extends StatelessWidget {
  final bool enabled;
  final ValueChanged<UploadSource> onPick;

  const SourceTiles({super.key, required this.enabled, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _tile(context, UploadSource.file, Icons.audio_file_rounded, 'Upload file'),
        const SizedBox(width: 10),
        _tile(context, UploadSource.record, Icons.mic_rounded, 'Record'),
        const SizedBox(width: 10),
        _tile(context, UploadSource.link, Icons.link_rounded, 'Paste link'),
      ],
    );
  }

  Widget _tile(BuildContext context, UploadSource source, IconData icon, String label) {
    final c = AppColors.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        enabled: enabled,
        child: Material(
          color: c.soft,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: enabled ? () => onPick(source) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 4),
              child: Column(children: [
                Icon(icon, size: 30, color: c.accent),
                const SizedBox(height: 8),
                Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.onSoft)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top of the "add song" step: a way back to the three tiles, and the
/// File / Record / Link tabs to switch source.
class ComposeHeader extends StatelessWidget {
  final UploadSource selected;
  final bool enabled;
  final VoidCallback onBack;
  final ValueChanged<UploadSource> onSwitch;

  const ComposeHeader({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onBack,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(children: [
      AppIconButton(
        icon: Icons.arrow_back_rounded,
        label: 'Back',
        size: 40,
        background: c.surface,
        foreground: c.text,
        onPressed: enabled ? onBack : null,
      ),
      const SizedBox(width: 4),
      Expanded(
        child: SourceSelector(selected: selected, enabled: enabled, onChanged: onSwitch),
      ),
    ]);
  }
}

/// Big inviting tinted area for choosing a file.
class PickArea extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hint;
  final bool enabled;
  final VoidCallback onTap;

  const PickArea({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      enabled: enabled,
      child: Material(
        color: c.soft.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 32, color: c.accent),
                  const SizedBox(height: 8),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: c.onSoft)),
                  if (hint != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(hint!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: c.muted)),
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
