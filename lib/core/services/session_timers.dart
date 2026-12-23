import 'dart:convert';

import '../repo/repository.dart';
import '../widgets/session_timer.dart';

/// Where a stopwatch lives between app launches. The settings table is already
/// on disk and is written before the app can be killed, so a running study,
/// lecture or gym session comes back with the time it has actually run.
const _prefix = 'timer_';

String timerKey(String kind) => '$_prefix$kind';

Future<void> saveSessionTimer(Repository repo, String kind, TimerSnapshot snap) async {
  await repo.setSetting(timerKey(kind), jsonEncode(snap.toJson()));
}

Future<TimerSnapshot?> loadSessionTimer(Repository repo, String kind) async {
  final settings = await repo.settings();
  final raw = settings[timerKey(kind)];
  if (raw == null || raw.isEmpty) return null;
  try {
    return TimerSnapshot.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
  } catch (_) {
    return null;
  }
}

Future<void> clearSessionTimer(Repository repo, String kind) async {
  await repo.setSetting(timerKey(kind), '');
}
