import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/focus/focus_stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// The statistics page as the plan-first page: a day half done, and a week with
/// two days missed.
Future<AppState> buildState(String tag, Map<int, int> daysBackToBlocks) async {
  final path = '${Directory.systemTemp.path}/dayflow_plan_${tag}_${DateTime.now().microsecondsSinceEpoch}.db';
  final db = await AppDatabase.open(path: path);
  final repo = Repository(db);
  await repo.setSetting('locale', 'ar');
  await repo.setSetting('theme', 'dark');
  await repo.setSetting('onboarded', '1');
  await repo.saveProfile(const Profile(name: 'مستخدم'));
  await repo.localizeSeedToArabic();

  final activities = (await repo.activities()).where((a) => a.enabled).toList();
  for (final entry in daysBackToBlocks.entries) {
    final day = DateTime.now().subtract(Duration(days: entry.key));
    for (var i = 0; i < entry.value && i < activities.length; i++) {
      await repo.upsertActivityLog(ActivityLog(
        id: 0,
        activityId: activities[i].id,
        date: dateKey(day),
        status: ActivityStatus.completed,
        minutesDone: activities[i].durationMin,
      ));
    }
  }
  final state = await loadAppState(repo);
  await db.close();
  final f = File(path);
  if (f.existsSync()) f.deleteSync();
  return state;
}

List<FocusSession> sessionsFor(AppState s, List<int> daysAgo) {
  final study = s.activities.firstWhere((a) => a.category == 'study');
  var id = 1;
  return [
    for (final d in daysAgo)
      FocusSession(
        id: id++,
        activityId: study.id,
        date: dateKey(DateTime.now().subtract(Duration(days: d))),
        minutes: 45,
        startedAt: DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day - d, 10, 15)
            .toIso8601String(),
        completed: true,
      ),
  ];
}


late AppState midDay;
late AppState missedWeek;
late List<FocusSession> midDaySessions;
late List<FocusSession> missedSessions;

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    // Built before the tests: real database I/O cannot run inside a widget
    // test's fake-async zone.
    midDay = await buildState('midway', {0: 4, 1: 6, 2: 0, 3: 5, 4: 7, 5: 3, 6: 4});
    midDaySessions = sessionsFor(midDay, [0, 0, 1, 2, 4]);
    missedWeek = await buildState('missed', {0: 2, 1: 7, 2: 0, 3: 6, 4: 0, 5: 8, 6: 5});
    missedSessions = sessionsFor(missedWeek, [0, 1, 3, 5, 6]);
  });

  testWidgets('a day half done', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(
      FocusStatsScreen(initialSessions: midDaySessions),
      midDay,
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/stats_plan_day_ar.png'));
  });

  testWidgets('a week with two days missed', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(
      FocusStatsScreen(initialSessions: missedSessions),
      missedWeek,
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/stats_plan_week_ar.png'));
  });
}
