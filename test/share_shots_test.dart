import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/dashboard/dashboard_screen.dart';
import 'package:dayflow/core/widgets/widgets.dart';
import 'package:dayflow/features/focus/focus_screen.dart';
import 'package:dayflow/features/focus/focus_stats_screen.dart';
import 'package:dayflow/features/guide/guide_screen.dart';
import 'package:dayflow/features/habits/habits_screen.dart';
import 'package:dayflow/features/my_day/my_day_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// Screenshots of the share build: the neutral day, Arabic, nothing personal.
void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    AppDatabase.shareSeedForTests = true;
    final path = '${Directory.systemTemp.path}/dayflow_shots_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    final repo = Repository(db);
    await repo.setSetting('locale', 'ar');
    await repo.setSetting('theme', 'dark');
    await repo.setSetting('onboarded', '1');
    await repo.localizeSeedToArabic();
    state = await loadAppState(repo);
    await db.close();
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
    AppDatabase.shareSeedForTests = false;
  });

  void tester_view(WidgetTester tester) {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  Future<void> shot(WidgetTester tester, Widget screen, String name) async {
    tester_view(tester);
    await tester.pumpWidget(visual.wrap(screen, state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/share_$name.png'));
  }

  testWidgets('share: front door', (t) => shot(t, const DashboardScreen(), 'home'));
  testWidgets('share: my day', (t) => shot(t, const MyDayScreen(), 'day'));
  testWidgets('share: focus timer', (t) => shot(t, const FocusScreen(), 'focus'));
  testWidgets('share: focus start', (t) async {
    tester_view(t);
    await t.pumpWidget(visual.wrap(const FocusScreen(), state));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byType(SurfaceCard).first);
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/share_focus2.png'));
  });

  testWidgets('share: statistics', (t) => shot(t, const FocusStatsScreen(initialSessions: []), 'stats'));
  testWidgets('share: habits', (t) => shot(t, const HabitsScreen(), 'habits'));
  testWidgets('share: guide', (t) => shot(t, const GuideScreen(), 'guide'));
}
