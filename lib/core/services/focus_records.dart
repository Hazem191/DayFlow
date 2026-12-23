import '../repo/repository.dart';
import 'focus_service.dart';

/// Writes the sessions the foreground service ended on its own into the
/// database. Called at launch and whenever the app comes back to the
/// foreground, so a session that finished while the app was closed still
/// counts towards the day and the statistics.
Future<int> drainPendingFocusRecords(
  Repository repo, {
  Future<List<PendingFocusRecord>> Function()? source,
}) async {
  final pending = await (source ?? FocusService.drainPending)();
  if (pending.isEmpty) return 0;
  var written = 0;
  for (final r in pending) {
    if (r.activityId == 0 || r.minutes < 1) continue;
    await repo.logFocusSession(
      activityId: r.activityId,
      minutes: r.minutes,
      completed: r.completed,
      startedAt: r.startedAt.toIso8601String(),
    );
    written++;
  }
  return written;
}
