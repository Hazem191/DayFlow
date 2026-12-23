import 'dart:convert';

import 'package:flutter/services.dart';

/// The state of the session the foreground service is showing, as the service
/// sees it. Null when nothing is running.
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

/// One session the service finished or stopped on its own.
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

  factory PendingFocusRecord.fromMap(Map<String, dynamic> m) => PendingFocusRecord(
        activityId: (m['activityId'] as num?)?.toInt() ?? 0,
        minutes: (m['minutes'] as num?)?.toInt() ?? 0,
        completed: (m['completed'] as bool?) ?? false,
        startedAt: DateTime.fromMillisecondsSinceEpoch((m['startedAt'] as num?)?.toInt() ?? 0),
      );
}

/// Starts, pauses, resumes and stops the Android foreground service that shows
/// the running focus session in the notification shade.
class FocusService {
  static const MethodChannel _channel = MethodChannel('com.dayflow.dayflow/focus');

  static Future<void> start({
    required int activityId,
    required String title,
    required Duration duration,
    bool breakMode = false,
    bool silent = false,
  }) async {
    await _invoke('start', {
      'activityId': activityId,
      'title': title,
      'durationMs': duration.inMilliseconds,
      'breakMode': breakMode,
      'silent': silent,
    });
  }

  static Future<void> pause() => _invoke('pause', const {});

  static Future<void> resume({int remainingMs = 0}) =>
      _invoke('resume', {'remainingMs': remainingMs});

  static Future<void> stop() => _invoke('stop', const {});

  /// Sessions the foreground service ended while the app was not running.
  /// Draining hands them over once, so the app can write them to the database.
  static Future<List<PendingFocusRecord>> drainPending() async {
    try {
      final raw = await _channel.invokeMethod<String>('pending');
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PendingFocusRecord.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  static Future<FocusServiceState?> current() async {
    try {
      final raw = await _channel.invokeMethod<String>('state');
      return FocusServiceState.fromJson(raw);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> _invoke(String method, Map<String, Object?> args) async {
    try {
      await _channel.invokeMethod<bool>(method, args);
    } on PlatformException {
      // The service is best effort: the in-app timer keeps working without it.
    } on MissingPluginException {
      // Same.
    }
  }

  /// The channel as the system holds it: importance, sound URI, whether
  /// notifications are on and whether Do Not Disturb is filtering them.
  static Future<Map<String, Object?>?> channelInfo() async {
    try {
      final raw = await _channel.invokeMethod<String>('channelInfo');
      if (raw == null || raw.isEmpty) return null;
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (_) {
      return null;
    }
  }

  /// Plays the alarm sound straight through the phone's audio, bypassing
  /// notifications entirely. The second half of the sound test.
  static Future<bool> playAlarmSound() async {
    try {
      return await _channel.invokeMethod<bool>('playAlarmSound') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Silences the alarm tone if it is still ringing, e.g. when the app opens
  /// after a session ended while he was away.
  static Future<void> stopAlarm() async {
    try {
      await _channel.invokeMethod<bool>('stopAlarmSound');
    } catch (_) {
      // Nothing to stop.
    }
  }
}
