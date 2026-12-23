import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/habits/habit_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// The new-habit screen, in Arabic, RTL, at phone size. A layout overflow or a
/// missing string shows up here before it reaches the phone.
void main() {
  late AppState state;
  late AppState enState;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_habit_editor_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    final repo = Repository(db);
    await repo.setSetting('locale', 'ar');
    await repo.setSetting('theme', 'dark');
    await repo.setSetting('onboarded', '1');
    await repo.saveProfile(const Profile(name: 'مستخدم'));
    state = await loadAppState(repo);
    await db.close();
    final f = File(path);
    if (f.existsSync()) f.deleteSync();

    final enPath = '${Directory.systemTemp.path}/dayflow_habit_editor_en_${DateTime.now().microsecondsSinceEpoch}.db';
    final enDb = await AppDatabase.open(path: enPath);
    final enRepo = Repository(enDb);
    await enRepo.setSetting('locale', 'en');
    await enRepo.setSetting('theme', 'dark');
    await enRepo.setSetting('onboarded', '1');
    enState = await loadAppState(enRepo);
    await enDb.close();
    final ef = File(enPath);
    if (ef.existsSync()) ef.deleteSync();
  });

  testWidgets('Arabic new-habit screen renders without overflow', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const HabitEditorScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    // Both names, the type chips and the day chips are on screen.
    expect(find.text('الاسم بالعربية'), findsOneWidget);
    expect(find.text('الاسم بالإنجليزية'), findsOneWidget);
    expect(find.text('كمية'), findsOneWidget);
    expect(find.text('كل يوم'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/habit_editor_ar.png'));
  });

  testWidgets('English new-habit screen renders without overflow', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const HabitEditorScreen(), enState));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text('Name in Arabic'), findsOneWidget);
  });
}
