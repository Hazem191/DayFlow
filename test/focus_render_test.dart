import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/focus/focus_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// The focus timer in Arabic: picking a task, then the running countdown.
void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_focus_${DateTime.now().microsecondsSinceEpoch}.db';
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

  testWidgets('Arabic focus timer: pick a task, then the running countdown', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(const FocusScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text('على أي شيء ستعمل؟'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/focus_pick_ar.png'));

    // Pick the first task in the list.
    await tester.tap(find.byType(InkWell).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    // Start it: the countdown shows the default 25 minutes.
    await tester.tap(find.text('ابدأ'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text('إيقاف مؤقت'), findsOneWidget);
    expect(find.textContaining(':'), findsWidgets);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/focus_running_ar.png'));
  });

  testWidgets('any number of minutes can be typed, not just the presets', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(const FocusScreen(), state));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    // The duration controls appear once a task is chosen.
    await tester.tap(find.byType(InkWell).first);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField).first, '37');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('37 دقيقة'), findsOneWidget);

    // A value outside the presets is accepted as typed.
    await tester.enterText(find.byType(TextField).first, '7');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('7 دقيقة'), findsOneWidget);
  });
}
