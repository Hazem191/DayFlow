import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/dashboard/dashboard_screen.dart';
import 'package:dayflow/features/my_day/my_day_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// Renders the dashboard and My Day from a genuine Arabic first run: a fresh
/// database, onboarding completed in Arabic with a name, the default modules,
/// and the seeded day localised through the same repository call the app uses.
/// This is the image handed to an Arabic-first person, so the content has to be
/// Arabic, not an English seed with an RTL shell.
void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_ar_first_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    final repo = Repository(db);
    await repo.setSetting('locale', 'ar');
    await repo.setSetting('theme', 'dark');
    await repo.setSetting('wake_min', '300');
    await repo.setSetting('bed_min', '1320');
    await repo.setSetting('study_target_min', '240');
    await repo.setSetting('reading_goal', '20');
    await repo.setSetting('gym_days', '1,3,5,6');
    await repo.setSetting('notifications', '1');
    await repo.setSetting('plan_start', dateKey(DateTime.now()));
    await repo.saveProfile(const Profile(name: 'مستخدم'));
    await repo.applyModules({'quran', 'lecture', 'gym', 'study', 'reading', 'work', 'sleep'});
    await repo.localizeSeedToArabic();
    await repo.setSetting('onboarded', '1');
    state = await loadAppState(repo);
    await db.close();
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  });

  testWidgets('Arabic first run: dashboard', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const DashboardScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/first_run_ar_profile_dashboard.png'));
  });

  testWidgets('Arabic first run: my day', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const MyDayScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/first_run_ar_profile_my_day.png'));
  });
}
