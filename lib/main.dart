import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/db/app_database.dart';
import 'core/repo/repository.dart';
import 'core/services/auto_backup.dart';
import 'core/services/focus_records.dart';
import 'core/services/focus_service.dart';
import 'core/services/background_sync.dart';
import 'core/services/notification_service.dart';
import 'core/state/app_store.dart';
import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('en');
  await initializeDateFormatting('ar');
  final database = await AppDatabase.open();
  // A fresh install speaks the phone's language from the very first screen.
  final repo = Repository(database);
  final settings = await repo.settings();
  if (settings['onboarded'] != '1') {
    final arabic = PlatformDispatcher.instance.locale.languageCode == 'ar';
    await repo.setSetting('locale', arabic ? 'ar' : 'en');
  }
  // Daily automatic backup into Downloads/DAYFLOW, so the data outlives an
  // uninstall. Not awaited: the first frame should not wait for a file write.
  unawaited(AutoBackup(repo).runIfDue());
  // Sessions the foreground service finished while the app was closed.
  unawaited(drainPendingFocusRecords(repo));
  // An alarm tone that is still ringing from that session is silenced now.
  unawaited(FocusService.stopAlarm());
  await NotificationService.instance.init();
  await registerBackgroundRefresh();
  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const DayflowApp(),
    ),
  );
}
