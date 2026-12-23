import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';

/// Handles a "done" tap on an activity reminder while the app is not running.
/// It runs in its own isolate, so it opens the database itself.
@pragma('vm:entry-point')
Future<void> notificationActionBackground(NotificationResponse response) async {
  if (response.actionId != 'done') return;
  final payload = response.payload ?? '';
  if (!payload.startsWith('activity:')) return;
  final id = int.tryParse(payload.substring('activity:'.length));
  if (id == null) return;

  WidgetsFlutterBinding.ensureInitialized();
  final db = await openDatabase(
    '${await getDatabasesPath()}/dayflow.db',
    readOnly: false,
  );
  try {
    final today = dateKey(DateTime.now());
    await db.insert(
      'activity_logs',
      {
        'activity_id': id,
        'date': today,
        'status': 'completed',
        'minutes_done': 0,
        'started_at': null,
        'ended_at': DateTime.now().toIso8601String(),
        'notes': '',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } finally {
    await db.close();
  }
}

/// Real Android local notifications.
///
/// Reminders are scheduled as absolute instants computed from the device's local
/// clock, so no timezone database lookup is needed. Each reminder is materialised
/// for the next [horizonDays] days. The horizon is refreshed whenever the app
/// runs, whenever settings change, and by a daily WorkManager job so reminders
/// keep firing even if the app is not opened for weeks.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _permissionGranted = false;
  bool _exactAllowed = false;
  static const int horizonDays = 14;

  bool get permissionGranted => _permissionGranted;
  bool get exactAlarmsAllowed => _exactAllowed;

  /// The end-of-session alert: its own high-importance channel with an alarm
  /// sound and vibration, so it is heard even when the phone is on silent. The
  /// silent variant exists for people who turn the sound off in Settings.
  /// v3: the app now ships its own alarm tone and names it explicitly. v2 let
  /// the channel take the phone's default notification sound, which on some
  /// ROMs is set to none, so a max-importance channel could still be silent.
  static const String focusEndChannelId = 'dayflow_focus_end_v3';
  static const String focusEndSilentChannelId = 'dayflow_focus_end_v3_silent';

  /// Channels from 1.6.x. Android never updates a channel once it exists, so
  /// they are deleted rather than reused, and nothing posts to them again.
  static const List<String> retiredChannels = [
    'dayflow_focus_end',
    'dayflow_focus_end_silent',
    'dayflow_focus_end_v2',
    'dayflow_focus_end_v2_silent',
  ];

  static final _focusEndChannel = AndroidNotificationDetails(
    focusEndChannelId,
    'Focus session end',
    channelDescription: 'Alerts you the moment a focus session finishes',
    importance: Importance.max,
    priority: Priority.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('focus_alarm'),
    enableVibration: true,
    vibrationPattern: Int64List.fromList(const [0, 700, 300, 700, 300, 700]),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    category: AndroidNotificationCategory.alarm,
    onlyAlertOnce: false,
    autoCancel: false,
    ongoing: false,
    styleInformation: const BigTextStyleInformation(''),
  );

  static const _focusEndSilentChannel = AndroidNotificationDetails(
    focusEndSilentChannelId,
    'Focus session end (silent)',
    channelDescription: 'Alerts you when a focus session finishes, without sound',
    importance: Importance.high,
    priority: Priority.high,
    playSound: false,
    enableVibration: false,
    onlyAlertOnce: false,
    autoCancel: false,
  );

  static const _channel = AndroidNotificationDetails(
    'dayflow_reminders',
    'DAYFLOW reminders',
    channelDescription: 'Activity, habit, sleep and study reminders',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (response) {
        // Foreground taps just open the app; nothing else to do here.
      },
      onDidReceiveBackgroundNotificationResponse: notificationActionBackground,
    );
    _ready = true;
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    for (final id in retiredChannels) {
      try {
        await androidPlugin?.deleteNotificationChannel(id);
      } catch (_) {
        // Nothing to delete on this device.
      }
    }
    await refreshPermission();
  }

  Future<bool> refreshPermission() async {
    if (!Platform.isAndroid) return true;
    final impl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (impl == null) return false;
    try {
      _permissionGranted = (await impl.areNotificationsEnabled()) ?? false;
      _exactAllowed = (await impl.canScheduleExactNotifications()) ?? false;
    } catch (_) {
      _permissionGranted = false;
      _exactAllowed = false;
    }
    return _permissionGranted;
  }

  Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return true;
    final impl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (impl == null) return false;
    try {
      _permissionGranted = (await impl.requestNotificationsPermission()) ?? false;
    } catch (_) {
      _permissionGranted = false;
    }
    return _permissionGranted;
  }

  /// Android 12+ only lets an app use exact alarms if the user grants it.
  Future<bool> requestExactAlarms() async {
    if (!Platform.isAndroid) return true;
    final impl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (impl == null) return false;
    try {
      await impl.requestExactAlarmsPermission();
      _exactAllowed = (await impl.canScheduleExactNotifications()) ?? false;
    } catch (_) {
      _exactAllowed = false;
    }
    return _exactAllowed;
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // A missing platform channel must never take the app down.
    }
  }

  /// Schedules every enabled reminder for the coming days. Stable ids mean a
  /// re-sync replaces the previous schedule instead of stacking duplicates.
  Future<void> syncReminders(List<Reminder> reminders, {required bool arabic}) async {
    try {
      await _sync(reminders, arabic: arabic);
    } catch (_) {
      // Scheduling is best effort; never crash the UI for a reminder.
    }
  }

  Future<void> _sync(List<Reminder> reminders, {required bool arabic}) async {
    if (!_ready) await init();
    await cancelAll();
    if (!_permissionGranted) return;

    final now = DateTime.now();
    for (final r in reminders) {
      if (!r.enabled) continue;
      final weekdays = r.weekdays.split(',').where((e) => e.isNotEmpty).map(int.parse).toSet();
      for (var offset = 0; offset < horizonDays; offset++) {
        final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
        if (!weekdays.contains(day.weekday)) continue;
        final when = DateTime(day.year, day.month, day.day, r.timeMin ~/ 60, r.timeMin % 60);
        if (!when.isAfter(now)) continue;
        final canTick = r.kind == 'activity' && r.refId != null;
        await _schedule(
          id: r.id * 100 + offset,
          when: when,
          title: 'DAYFLOW',
          body: arabic ? 'حان وقت: ${r.title}' : 'Time for: ${r.title}',
          payload: canTick ? 'activity:${r.refId}' : 'reminder',
          actions: canTick
              ? [
                  AndroidNotificationAction(
                    'done',
                    arabic ? 'تم' : 'Mark done',
                    showsUserInterface: false,
                    cancelNotification: true,
                  ),
                ]
              : null,
        );
      }
    }
  }

  Future<void> _schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required String payload,
    List<AndroidNotificationAction>? actions,
  }) async {
    final details = AndroidNotificationDetails(
      _channel.channelId,
      _channel.channelName,
      channelDescription: _channel.channelDescription,
      importance: _channel.importance,
      priority: _channel.priority,
      actions: actions,
    );
    final tzWhen = tz.TZDateTime.from(when, tz.UTC);
    final modes = _exactAllowed
        ? [AndroidScheduleMode.exactAllowWhileIdle, AndroidScheduleMode.inexactAllowWhileIdle]
        : [AndroidScheduleMode.inexactAllowWhileIdle];
    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzWhen,
          NotificationDetails(android: details),
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          payload: payload,
        );
        return;
      } catch (_) {
        // Try the next mode, then give up quietly.
      }
    }
  }

  /// Fires once when a focus countdown should end, so it arrives with the
  /// screen off or the app in the background. [id] 9001 is reserved for it.
  Future<void> scheduleFocusEnd({
    required DateTime when,
    required String title,
    required String body,
    bool sound = true,
  }) async {
    try {
      if (!_ready) await init();
      if (!_permissionGranted) return;
      await _plugin.cancel(9001);
      final details = NotificationDetails(
        android: sound ? _focusEndChannel : _focusEndSilentChannel,
      );
      final tzWhen = tz.TZDateTime.from(when, tz.UTC);
      final modes = _exactAllowed
          ? [AndroidScheduleMode.exactAllowWhileIdle, AndroidScheduleMode.inexactAllowWhileIdle]
          : [AndroidScheduleMode.inexactAllowWhileIdle];
      for (final mode in modes) {
        try {
          await _plugin.zonedSchedule(
            9001,
            title,
            body,
            tzWhen,
            details,
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'focus',
          );
          return;
        } catch (_) {
          // Try the next mode, then give up quietly.
        }
      }
    } catch (_) {
      // Best effort: the in-app alert still fires.
    }
  }

  Future<void> cancelFocusEnd() async {
    try {
      if (!_ready) await init();
      await _plugin.cancel(9001);
    } catch (_) {
      // Nothing to cancel.
    }
  }

  Future<void> showNow(int id, String title, String body) async {
    if (!_ready || !_permissionGranted) return;
    await _plugin.show(id, title, body, const NotificationDetails(android: _channel));
  }

  /// Posts an immediate notification on the very channel the end-of-session
  /// alarm uses. One press of the Settings test button proves whether that
  /// channel makes a sound on this phone.
  Future<bool> showFocusSoundTest({bool sound = true}) async {
    if (!_ready) await init();
    try {
      await _plugin.show(
        9002,
        'DAYFLOW — اختبار صوت المؤقت',
        sound ? 'هذا هو نفس صوت نهاية جلسة التركيز.' : 'القناة الصامتة (الصوت مغلق من الإعدادات).',
        NotificationDetails(android: sound ? _focusEndChannel : _focusEndSilentChannel),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
