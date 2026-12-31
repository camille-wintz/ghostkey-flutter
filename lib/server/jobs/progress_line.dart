import '../dto/jobs.dart';

/// A job's progress as one line under a button or in a banner: its own words,
/// and how far through them it is. Null when it has not said anything yet.
String? progressLine(JobProgress? progress) {
  if (progress == null) return null;
  if (progress.indeterminate || progress.total <= 0) {
    return progress.label.isEmpty ? null : progress.label;
  }
  final label = progress.label.isEmpty ? 'Importing' : progress.label;
  return '$label — ${progress.current} of ${progress.total}';
}
