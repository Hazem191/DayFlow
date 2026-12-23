import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:workmanager/workmanager.dart';

import '../db/app_database.dart';
import '../repo/repository.dart';
import 'auto_backup.dart';
import 'notification_service.dart';
import 'widget_bridge.dart';

const backgroundTaskName = 'dayflow-daily-refresh';

/// Re-reads the reminder settings from the database and re-arms the notification
/// horizon. Safe to call from any isolate: it opens and closes its own database.
Future<void> refreshRemindersFromStorage() async {
  final db = await AppDatabase.open();
  // The daily background job is also the backup cadence: once a day, outside
  // the app's private storage, so a reinstall does not lose everything.
  try {
    await AutoBackup(Repository(db)).runIfDue();
  } catch (_) {
    // A failed backup must never stop the reminders from being re-armed.
  }
  try {
    final repo = Repository(db);
    final settings = await repo.settings();
    final notificationsOn = (settings['notifications'] ?? '1') == '1';
    final arabic = (settings['locale'] ?? 'en') == 'ar';
    final reminders = await repo.reminders();
    await NotificationService.instance.init();
    if (!notificationsOn) {
      await NotificationService.instance.cancelAll();
      return;
    }
    await NotificationService.instance.syncReminders(reminders, arabic: arabic);
  } finally {
    await db.close();
  }
}

@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await refreshRemindersFromStorage();
    } catch (e) {
      debugPrint('dayflow background reminder sync failed: $e');
    }
    try {
      await WidgetBridge.refreshFromStorage();
    } catch (_) {
      // A widget refresh failure must not fail the work item.
    }
    // Returning true lets the OS keep the daily cadence.
    return true;
  });
}

/// Registers the daily job that keeps reminders alive without the app running.
/// WorkManager persists this across reboots and re-registering is idempotent.
Future<void> registerBackgroundRefresh() async {
  if (!Platform.isAndroid) return;
  try {
    await Workmanager().initialize(backgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      backgroundTaskName,
      backgroundTaskName,
      frequency: const Duration(hours: 24),
      initialDelay: const Duration(minutes: 20),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } on PlatformException catch (e) {
    debugPrint('dayflow: could not register background refresh: $e');
  }
}

/// Runs the refresh immediately from the app (used after settings changes).
Future<void> refreshRemindersNow() async {
  try {
    await refreshRemindersFromStorage();
  } catch (_) {
    // The in-app sync already covers this; the background job will retry.
  }
}
