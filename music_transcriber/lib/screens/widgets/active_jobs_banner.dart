import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/job.dart';
import '../../models/job_status.dart';
import '../../services/transcription_api_service.dart';
import '../../utils/stage_clock.dart';

/// Songs this computer is processing right now, whoever asked for them (this
/// window, the phone or the website), with their stage and progress. It only
/// watches: finishing a song here never opens it, and nothing is shown when the
/// computer is idle.
class ActiveJobsBanner extends StatefulWidget {
  final TranscriptionApiService apiService;
  const ActiveJobsBanner({super.key, required this.apiService});

  @override
  State<ActiveJobsBanner> createState() => _ActiveJobsBannerState();
}

class _ActiveJobsBannerState extends State<ActiveJobsBanner> {
  static const _every = Duration(seconds: 5);
  Timer? _timer;
  List<JobListItem> _jobs = const [];
  final Map<String, JobStatusResponse> _details = {};
  final Map<String, StageClock> _clocks = {};
  double? _cpu;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(_every, (_) => _check());
    // Re-draw each second so the running stage's time counts up.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _jobs.isNotEmpty) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    final answers = await Future.wait([
      widget.apiService.listJobs(status: 'processing'),
      widget.apiService.listJobs(status: 'queued'),
    ]);
    if (!mounted) return;
    final jobs = [
      for (final answer in answers)
        if (answer.isSuccess && answer.data != null) ...answer.data!.jobs,
    ];
    final details = await Future.wait(
        [for (final job in jobs) widget.apiService.getJobStatus(job.id)]);
    if (!mounted) return;
    setState(() {
      _jobs = jobs;
      _details.clear();
      _clocks.clear();
      _cpu = null;
      for (var i = 0; i < jobs.length; i++) {
        final status = details[i].isSuccess ? details[i].data : null;
        if (status == null) continue;
        _details[jobs[i].id] = status;
        _clocks[jobs[i].id] = StageClock.fromStatus(status);
        _cpu = status.cpuPercent ?? _cpu;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_jobs.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text('Working on this Mac',
                        style: theme.textTheme.titleSmall)),
                if (_cpu != null)
                  Text('CPU ${_cpu!.round()}%', style: theme.textTheme.bodySmall),
              ],
            ),
            for (final job in _jobs) ...[
              const SizedBox(height: 12),
              Text(job.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              LinearProgressIndicator(value: job.progress > 0 ? job.progress / 100 : null),
              const SizedBox(height: 4),
              Text(describeActiveJob(job), style: theme.textTheme.bodySmall),
              if (_clocks[job.id] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(describeStageTimes(_clocks[job.id]!),
                      style: theme.textTheme.bodySmall),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Separating vocals · 42%", or "Waiting to start" before it begins.
String describeActiveJob(JobListItem job) {
  if (job.status != JobStatus.processing) return 'Waiting to start';
  final stage = job.stage;
  final name = stage == null || stage.isEmpty
      ? 'Starting'
      : '${stage[0].toUpperCase()}${stage.substring(1).replaceAll('_', ' ')}';
  return '$name · ${job.progress}%';
}

/// "Download 12s · Separation 2m 40s · Transcription 5s" in pipeline order.
String describeStageTimes(StageClock clock) {
  final parts = <String>[];
  for (final stage in ProcessingStage.values) {
    final label = clock.labelFor(stage.name);
    if (label != null) {
      parts.add('${stage.name[0].toUpperCase()}${stage.name.substring(1)} $label');
    }
  }
  return parts.join(' · ');
}
