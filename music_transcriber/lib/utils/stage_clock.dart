import '../models/job_status.dart';

/// Turns server stage timings into display text: a running stage counts up
/// live, a finished one shows how long it took.
class StageClock {
  final Map<String, StageTiming> timings;

  /// Server clock minus this device's clock at the moment the status arrived,
  /// so the live count is right even if the two clocks disagree.
  final double offsetSeconds;

  const StageClock(this.timings, {this.offsetSeconds = 0});

  factory StageClock.fromStatus(JobStatusResponse status) {
    final server = status.serverTime;
    final local = DateTime.now().millisecondsSinceEpoch / 1000;
    return StageClock(status.stageTimings,
        offsetSeconds: server == null ? 0 : server - local);
  }

  /// Seconds spent in [stage], or null if it has not started.
  double? secondsFor(String stage) {
    final t = timings[stage];
    if (t == null) return null;
    if (t.seconds != null) return t.seconds;
    final now = DateTime.now().millisecondsSinceEpoch / 1000 + offsetSeconds;
    return (now - t.start).clamp(0, double.infinity).toDouble();
  }

  String? labelFor(String stage) {
    final s = secondsFor(stage);
    return s == null ? null : formatDuration(s);
  }
}

/// "42s", "3m 05s", "1h 02m".
String formatDuration(double seconds) {
  final total = seconds.round();
  if (total < 60) return '${total}s';
  final m = total ~/ 60;
  if (total < 3600) return '${m}m ${(total % 60).toString().padLeft(2, '0')}s';
  return '${total ~/ 3600}h ${(m % 60).toString().padLeft(2, '0')}m';
}
