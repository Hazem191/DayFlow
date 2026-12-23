import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/dashboard/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// The front door as a real Arabic first run actually looks: the seeded day,
/// localised, not a hand-built fixture.
void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_front_${DateTime.now().microsecondsSinceEpoch}.db';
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

  testWidgets('Arabic front door: the day is Arabic, nothing is clipped', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(const DashboardScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    // The day he reads must be Arabic.
    expect(find.text('Wake up'), findsNothing);
    expect(find.text('Reading'), findsNothing);
    expect(find.text('التالي'), findsOneWidget);

    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/front_door_ar.png'));
  });
}
