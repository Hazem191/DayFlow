import 'dart:convert';

class FocusServiceState {
  FocusServiceState({
    required this.title,
    required this.activityId,
    required this.endAt,
    required this.remainingMs,
    required this.paused,
    required this.breakMode,
  });

  final String title;
  final int activityId;
  final DateTime? endAt;
  final int remainingMs;
  final bool paused;
  final bool breakMode;

  /// Same contract as the native build, so the app code compiles on both.
  static FocusServiceState? fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final endAt = (m['endAt'] as num?)?.toInt() ?? 0;
      return FocusServiceState(
        title: (m['title'] as String?) ?? '',
        activityId: (m['activityId'] as num?)?.toInt() ?? 0,
        endAt: endAt == 0 ? null : DateTime.fromMillisecondsSinceEpoch(endAt),
        remainingMs: (m['remaining'] as num?)?.toInt() ?? 0,
        paused: (m['paused'] as bool?) ?? false,
        breakMode: (m['breakMode'] as bool?) ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}

class PendingFocusRecord {
  PendingFocusRecord({
    required this.activityId,
    required this.minutes,
    required this.completed,
    required this.startedAt,
  });

  final int activityId;
  final int minutes;
  final bool completed;
  final DateTime startedAt;
}

/// Web build: no foreground service, so every call does nothing.
class FocusService {
  static Future<void> start({
    required int activityId,
    required String title,
    required Duration duration,
    bool breakMode = false,
    bool silent = false,
  }) async {}

  static Future<void> pause() async {}

  static Future<void> resume({int remainingMs = 0}) async {}

  static Future<void> stop() async {}

  static Future<FocusServiceState?> current() async => null;

  static Future<List<PendingFocusRecord>> drainPending() async => const [];

  static Future<Map<String, Object?>?> channelInfo() async => null;

  static Future<bool> playAlarmSound() async => false;

  static Future<void> stopAlarm() async {}
}
