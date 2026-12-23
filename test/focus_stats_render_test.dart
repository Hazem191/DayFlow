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

/// The statistics screen in Arabic, once with real sessions and once with none.
void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_stats_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    final repo = Repository(db);
    await repo.setSetting('locale', 'ar');
    await repo.setSetting('theme', 'dark');
    await repo.setSetting('onboarded', '1');
    await repo.saveProfile(const Profile(name: 'مستخدم'));
    await repo.localizeSeedToArabic();
    state = await loadAppState(repo);
    await db.close();
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  });

  List<FocusSession> sample(AppState s) {
    final study = s.activities.firstWhere((a) => a.category == 'study');
    final quran = s.activities.firstWhere((a) => a.category == 'quran');
    final now = DateTime.now();
    String at(int daysAgo, int hour) =>
        DateTime(now.year, now.month, now.day - daysAgo, hour, 10).toIso8601String();
    String day(int daysAgo) {
      final d = DateTime(now.year, now.month, now.day - daysAgo);
      return dateKey(d);
    }

    return [
      FocusSession(id: 1, activityId: study.id, date: day(0), minutes: 60, startedAt: at(0, 9), completed: true),
      FocusSession(id: 2, activityId: quran.id, date: day(0), minutes: 25, startedAt: at(0, 17), completed: true),
      FocusSession(id: 3, activityId: study.id, date: day(1), minutes: 25, startedAt: at(1, 10), completed: true),
      FocusSession(id: 4, activityId: study.id, date: day(2), minutes: 45, startedAt: at(2, 21), completed: true),
      FocusSession(id: 5, activityId: quran.id, date: day(4), minutes: 30, startedAt: at(4, 8), completed: true),
      FocusSession(id: 6, activityId: study.id, date: day(9), minutes: 40, startedAt: at(9, 19), completed: true),
    ];
  }

  testWidgets('statistics with sessions', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(FocusStatsScreen(initialSessions: sample(state)), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/stats_data_ar.png'));

    // The lower half: the lifetime figures and the sessions behind the numbers.
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/stats_data_ar_bottom.png'));
  });

  testWidgets('statistics with nothing yet', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(const FocusStatsScreen(initialSessions: []), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/stats_empty_ar.png'));
  });
}
