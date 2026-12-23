import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/app_database.dart';
import '../models/models.dart';
import '../repo/repository.dart';
import '../state/app_store.dart';

/// Keeps the Android home-screen widget in step with the app.
///
/// The widget reads a small JSON snapshot from SharedPreferences, so it can
/// render without running Flutter. The app pushes a fresh snapshot whenever its
/// data changes; the daily background job refreshes it too.
class WidgetBridge {
  static const _channel = MethodChannel('com.dayflow.dayflow/widget');
  static const prefsKey = 'dayflow_widget_json';

  static Future<void> push(Map<String, Object?> snapshot) async {
    if (!Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, jsonEncode(snapshot));
    try {
      await _channel.invokeMethod('update');
    } on PlatformException {
      // No widget host, or the channel is not ready: the snapshot is stored.
    } on MissingPluginException {
      // Same.
    }
  }

  /// Snapshot for the current app state (already loaded in memory).
  static Map<String, Object?> snapshotFor(AppState state) {
    final arabic = state.isArabic;
    final next = state.nextActivity;
    return {
      'date': DateFormat.MMMMEEEEd(arabic ? 'ar' : 'en').format(DateTime.now()),
      'percent': state.completionPercent,
      'done': state.completedCount,
      'total': state.progressActivities.length,
      'nextTitle': next?.title ?? '',
      'nextTime': next == null ? '' : timeLabel(next.startMin, arabic: arabic),
      'hasNext': next != null,
      'rtl': arabic,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
  }

  static Future<void> pushFromState(AppState state) => push(snapshotFor(state));

  /// Rebuilds the snapshot straight from the database, for the background job.
  static Future<void> refreshFromStorage() async {
    if (!Platform.isAndroid) return;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');

    final db = await AppDatabase.open();
    try {
      final repo = Repository(db);
      final settings = await repo.settings();
      final arabic = (settings['locale'] ?? 'en') == 'ar';
      final now = DateTime.now();
      final today = dateKey(now);
      final activities = await repo.activities();
      final logs = await repo.activityLogsFor(today);

      final todays = activities
          .where((a) => a.enabled && recurrenceMatches(a.recurrence, now, a.createdDate))
          .toList()
        ..sort((a, b) => a.startMin.compareTo(b.startMin));
      final counted = todays.where((a) => a.category != 'break' && a.category != 'sleep').toList();
      final done = counted
          .where((a) => logs[a.id]?.status == ActivityStatus.completed)
          .length;
      final pending = todays.where((a) {
        final s = logs[a.id]?.status ?? ActivityStatus.notStarted;
        return s != ActivityStatus.completed && s != ActivityStatus.skipped;
      }).toList();
      final nowMin = now.hour * 60 + now.minute;
      final upcoming = pending.where((a) => a.endMin > nowMin).toList();
      final next = upcoming.isNotEmpty ? upcoming.first : (pending.isNotEmpty ? pending.last : null);
      final percent = counted.isEmpty ? 0 : ((done / counted.length) * 100).round();

      await push({
        'date': DateFormat.MMMMEEEEd(arabic ? 'ar' : 'en').format(now),
        'percent': percent,
        'done': done,
        'total': counted.length,
        'nextTitle': next?.title ?? '',
        'nextTime': next == null ? '' : timeLabel(next.startMin, arabic: arabic),
        'hasNext': next != null,
        'rtl': arabic,
        'updatedAt': now.millisecondsSinceEpoch,
      });
    } finally {
      await db.close();
    }
  }
}
