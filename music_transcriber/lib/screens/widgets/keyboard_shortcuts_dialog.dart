import 'package:flutter/material.dart';

/// One titled block of shortcuts in the dialog.
class ShortcutGroup {
  final String title;
  final List<(String keys, String action)> rows;
  const ShortcutGroup(this.title, this.rows);
}

/// Every shortcut, grouped. Keep in sync with `_handleKeyEvent` (see CLAUDE.md).
const shortcutGroups = <ShortcutGroup>[
  ShortcutGroup('Playback', [
    ('Space', 'Play / Pause'),
    ('Enter', 'Back to the start'),
    ('0', 'Seek to start'),
    ('1 – 9', 'Seek to 10% – 90%'),
    ('←', 'Seek back 1s'),
    ('→', 'Seek forward 1s'),
    ('⌘←', 'Seek back 5s'),
    ('⌘→', 'Seek forward 5s'),
    ('J / L', 'Seek back / forward 5s'),
    ('Home / End', 'Start / end (of the cycle if on)'),
    ('G', 'Go to cycle start'),
    ('K', 'Count-in on / off'),
  ]),
  ShortcutGroup('Cycle and view', [
    ('C', 'Cycle (loop) on / off'),
    ('I / O', 'Set cycle start / end at playhead'),
    ('A', 'Toggle auto-scroll'),
    ('S', 'Sargam / Western notation'),
    ('V / B / N', 'Show / hide Vocals / Bass / Other'),
    ('R', 'Reset zoom'),
    ('↑', 'Pan view up'),
    ('↓', 'Pan view down'),
    ('+', 'Zoom in (vertical)'),
    ('-', 'Zoom out (vertical)'),
    ('⇧+', 'Zoom in (horizontal)'),
    ('⇧-', 'Zoom out (horizontal)'),
    ('Pinch', 'Zoom time (trackpad)'),
    ('⇧ + Pinch', 'Zoom pitch (trackpad)'),
  ]),
  ShortcutGroup('Practice', [
    ('⌘⇧↑', 'Pitch up 1 semitone'),
    ('⌘⇧↓', 'Pitch down 1 semitone'),
    ('⇧ <', 'Slow down'),
    ('⇧ >', 'Speed up'),
    ('\\', 'Reset speed to 1×'),
    ('T', 'Toggle tanpura drone'),
  ]),
];

/// Keyboard shortcuts in three groups. Wide screens get three columns; narrow
/// ones stack them. The body scrolls, so nothing can fall off the screen.
class KeyboardShortcutsDialog extends StatelessWidget {
  const KeyboardShortcutsDialog({super.key});

  static const _maxWidth = 900.0;
  static const _wideFrom = 620.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _maxWidth,
          maxHeight: size.height - 32,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.keyboard_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Keyboard Shortcuts', style: theme.textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: LayoutBuilder(
                    builder: (context, constraints) => constraints.maxWidth >= _wideFrom
                        ? _columns(context)
                        : _stacked(context),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _columns(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < shortcutGroups.length; i++) ...[
              if (i > 0) const SizedBox(width: 24),
              Expanded(child: _group(context, shortcutGroups[i])),
            ],
          ],
        ),
      );

  Widget _stacked(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in shortcutGroups) ...[
            _group(context, group),
            const SizedBox(height: 16),
          ],
        ],
      );

  Widget _group(BuildContext context, ShortcutGroup group) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          group.title.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        for (final (keys, action) in group.rows) _row(context, keys, action),
      ],
    );
  }

  Widget _row(BuildContext context, String keys, String action) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 64),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Text(
              keys,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(action, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }

  /// Show the keyboard shortcuts dialog
  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const KeyboardShortcutsDialog(),
    );
  }
}
