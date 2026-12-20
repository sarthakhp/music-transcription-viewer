import 'package:flutter/material.dart';
import '../design/app_colors.dart';
import '../design/app_icon_button.dart';
import '../design/app_pill.dart';
import '../models/audio_content_type.dart';
import '../models/job.dart';

/// One song row: source badge, a title that wraps to two lines, quiet details,
/// then a separate retry/delete button and a chevron.
class JobListTile extends StatefulWidget {
  final JobListItem job;
  final BorderRadius radius;
  final VoidCallback onTap;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onRetry;
  final VoidCallback? onReprocess;
  final bool isFailed;

  const JobListTile({
    super.key,
    required this.job,
    required this.radius,
    required this.onTap,
    this.onDelete,
    this.onRetry,
    this.onReprocess,
    this.isFailed = false,
  });

  @override
  State<JobListTile> createState() => _JobListTileState();
}

class _JobListTileState extends State<JobListTile> {
  bool _hovered = false;
  bool _deleting = false;
  bool _retrying = false;

  Future<void> _retry() async {
    if (widget.onRetry == null) return;
    setState(() => _retrying = true);
    try {
      await widget.onRetry!();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<void> _delete() async {
    if (widget.onDelete == null) return;
    final job = widget.job;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete song'),
        content: Text(job.storage == JobStorage.synced
            ? 'Remove "${job.displayName}" from this device?\n\nIt stays in the cloud, and you can download it again later.'
            : 'Delete "${job.displayName}"?\n\nThis permanently deletes all of its data.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _deleting = true);
      try {
        await widget.onDelete!();
      } finally {
        if (mounted) setState(() => _deleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final job = widget.job;
    final failed = widget.isFailed;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: _hovered ? Color.alphaBlend(c.soft.withValues(alpha: 0.35), c.card) : c.card,
          borderRadius: widget.radius,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: widget.radius,
            onTap: _deleting ? null : widget.onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                _Badge(isLink: job.isUrlSource, failed: failed),
                const SizedBox(width: 12),
                Expanded(child: _text(context, c)),
                const SizedBox(width: 4),
                ..._actions(c),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _text(BuildContext context, AppColors c) {
    final job = widget.job;
    final detail = TextStyle(
        fontSize: 12.5, color: c.muted, fontFeatures: tabularFigures);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(job.displayName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 15,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: c.text)),
      const SizedBox(height: 6),
      if (widget.isFailed)
        Text(
            job.errorMessage?.isNotEmpty == true
                ? job.errorMessage!
                : 'Processing failed',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12.5, color: Theme.of(context).colorScheme.error))
      else
        Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(job.durationFormatted, style: detail),
          Text('${job.tempoBpm.toStringAsFixed(0)} BPM', style: detail),
          if (job.audioType != AudioContentType.vocals)
            Text('${job.numChords} chords', style: detail),
          if (job.audioType != AudioContentType.mixed) _TypePill(job.audioType),
          if (job.storage != null) _storage(job.storage!, detail),
          Text(job.createdAtFormatted, style: detail),
        ]),
    ]);
  }

  Widget _storage(JobStorage s, TextStyle style) {
    final (icon, label) = switch (s) {
      JobStorage.deviceOnly => (Icons.computer_rounded, 'On device'),
      JobStorage.cloudOnly => (Icons.cloud_download_outlined, 'Cloud'),
      JobStorage.synced => (Icons.cloud_done_outlined, 'Synced'),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: style.color),
      const SizedBox(width: 4),
      Text(label, style: style),
    ]);
  }

  List<Widget> _actions(AppColors c) {
    if (widget.isFailed) {
      return [
        if (widget.onRetry != null)
          AppPill(
            label: _retrying ? 'Retrying' : 'Retry',
            icon: Icons.refresh_rounded,
            semanticLabel: 'Retry',
            active: true,
            onTap: _retrying ? null : _retry,
          ),
        const SizedBox(width: 8),
      ];
    }
    return [
      if (widget.onReprocess != null)
        AppIconButton(
          icon: Icons.replay_rounded,
          label: 'Process again',
          size: 40,
          iconSize: 20,
          background: c.soft,
          foreground: c.onSoft,
          onPressed: widget.onReprocess,
        ),
      if (widget.onDelete != null)
        AppIconButton(
          icon: Icons.delete_outline_rounded,
          label: 'Delete song',
          size: 40,
          iconSize: 20,
          background: c.surface,
          foreground: Theme.of(context).colorScheme.error,
          onPressed: _deleting ? null : _delete,
        ),
      Padding(
        padding: const EdgeInsets.only(left: 2, right: 8),
        child: Icon(Icons.chevron_right_rounded,
            color: c.muted.withValues(alpha: 0.6), size: 22),
      ),
    ];
  }
}

class _Badge extends StatelessWidget {
  final bool isLink, failed;
  const _Badge({required this.isLink, required this.failed});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final err = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
          color: failed ? err.errorContainer : c.soft,
          borderRadius: BorderRadius.circular(14)),
      child: Icon(isLink ? Icons.link_rounded : Icons.audio_file_rounded,
          size: 22, color: failed ? err.error : c.onSoft),
    );
  }
}

class _TypePill extends StatelessWidget {
  final AudioContentType type;
  const _TypePill(this.type);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
          color: c.surface, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(type == AudioContentType.vocals ? Icons.mic_rounded : Icons.piano_rounded,
            size: 12, color: c.muted),
        const SizedBox(width: 4),
        Text(type.label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.muted)),
      ]),
    );
  }
}
