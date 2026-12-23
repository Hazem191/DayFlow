import '../../core/models/models.dart';
import '../../core/services/focus_service.dart';

/// What a restored session should show. Kept out of the widget so the mapping
/// from the service's record to the screen can be tested directly.
class RestoredFocus {
  RestoredFocus({required this.activity, required this.remaining, required this.running, required this.breakMode});

  final Activity activity;
  final Duration remaining;
  final bool running;
  final bool breakMode;

  static RestoredFocus? from(FocusServiceState? service, List<Activity> activities) {
    if (service == null) return null;
    final matches = activities.where((a) => a.id == service.activityId).toList();
    // The task can be gone (deleted or edited away) while the session runs. The
    // service still knows its name, so the screen restores that rather than
    // pretending nothing is running.
    final activity = matches.isNotEmpty
        ? matches.first
        : (service.title.isEmpty
            ? null
            : Activity(
                id: service.activityId,
                title: service.title,
                category: 'focus',
                startMin: 0,
                durationMin: service.remainingMs ~/ 60000,
                createdDate: '',
              ));
    if (activity == null) return null;
    final remaining = service.paused
        ? Duration(milliseconds: service.remainingMs)
        : (service.endAt == null ? Duration.zero : service.endAt!.difference(DateTime.now()));
    if (remaining <= Duration.zero) return null;
    return RestoredFocus(
      activity: activity,
      remaining: remaining,
      running: !service.paused,
      breakMode: service.breakMode,
    );
  }
}
