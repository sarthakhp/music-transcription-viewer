import 'package:flutter/material.dart';
import '../design/app_colors.dart';
import '../design/app_pill.dart';
import '../design/app_section_header.dart';
import '../models/job.dart';
import 'job_list_tile.dart';

/// The song library (or the failed-songs list): a heading on the canvas and
/// the songs stacked as one connected group, no outer box.
class JobListCard extends StatelessWidget {
  final List<JobListItem> jobs;
  final Function(String jobId) onJobSelected;
  final Future<void> Function(String jobId)? onJobDeleted;
  final Future<void> Function(String jobId)? onJobRetry;

  /// Offers "Process again" on each finished song.
  final void Function(JobListItem job)? onReprocess;
  final bool isLoading;
  final String title;

  /// Failed style: error message instead of details, and a Retry button.
  final bool isFailedList;

  /// Size to content instead of filling the available height.
  final bool shrinkWrap;

  /// With [previewCount] set and [showAll] false, only that many songs show,
  /// followed by a pill that calls [onToggleShowAll].
  final int? previewCount;
  final bool showAll;
  final VoidCallback? onToggleShowAll;

  const JobListCard({
    super.key,
    required this.jobs,
    required this.onJobSelected,
    this.onJobDeleted,
    this.onJobRetry,
    this.onReprocess,
    this.isLoading = false,
    this.title = 'Your Songs',
    this.isFailedList = false,
    this.shrinkWrap = false,
    this.previewCount,
    this.showAll = false,
    this.onToggleShowAll,
  });

  static const _outer = Radius.circular(28);
  static const _inner = Radius.circular(10);

  BorderRadius _radiusFor(int i, int count) => BorderRadius.only(
        topLeft: i == 0 ? _outer : _inner,
        topRight: i == 0 ? _outer : _inner,
        bottomLeft: i == count - 1 ? _outer : _inner,
        bottomRight: i == count - 1 ? _outer : _inner,
      );

  @override
  Widget build(BuildContext context) {
    final header = AppSectionHeader(
      title: title,
      count: jobs.isEmpty ? null : '${jobs.length} ${jobs.length == 1 ? 'song' : 'songs'}',
    );

    if (isLoading || jobs.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        isLoading ? const _LoadingCard() : const _EmptyCard(),
      ]);
    }

    final preview = previewCount;
    final canCollapse =
        onToggleShowAll != null && preview != null && jobs.length > preview;
    final visible = canCollapse && !showAll ? preview : jobs.length;

    final list = ListView.separated(
      padding: const EdgeInsets.only(bottom: 8),
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const ClampingScrollPhysics() : null,
      itemCount: visible,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, i) {
        final job = jobs[i];
        return JobListTile(
          job: job,
          isFailed: isFailedList,
          radius: _radiusFor(i, visible),
          onTap: isFailedList
              ? (onJobRetry != null ? () => onJobRetry!(job.id) : () {})
              : () => onJobSelected(job.id),
          // Cloud-only jobs have nothing on this device to delete.
          onDelete: onJobDeleted != null && job.storage != JobStorage.cloudOnly
              ? () => onJobDeleted!(job.id)
              : null,
          onRetry: onJobRetry != null ? () => onJobRetry!(job.id) : null,
          onReprocess:
              !isFailedList && onReprocess != null ? () => onReprocess!(job) : null,
        );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      children: [
        header,
        if (shrinkWrap) Flexible(child: list) else Expanded(child: list),
        if (canCollapse)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: AppPill(
                label: showAll ? 'Show fewer' : 'Show all ${jobs.length} songs',
                icon: showAll
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                semanticLabel: showAll ? 'Show fewer songs' : 'Show all songs',
                active: true,
                onTap: onToggleShowAll,
              ),
            ),
          ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(28),
      decoration:
          BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(28)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 3, color: c.accent)),
        const SizedBox(height: 14),
        Text('Loading your songs...', style: TextStyle(color: c.muted)),
      ]),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration:
          BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(28)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
              color: c.soft, borderRadius: BorderRadius.circular(18)),
          child: Icon(Icons.library_music_rounded, color: c.onSoft, size: 28),
        ),
        const SizedBox(height: 14),
        Text('No songs yet',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: c.text)),
        const SizedBox(height: 6),
        Text('Upload a file, record, or paste a link above to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.muted)),
      ]),
    );
  }
}
