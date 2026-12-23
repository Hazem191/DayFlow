import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayflow/features/log_session/log_session_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_visual_test.dart' as visual;

/// The manual entry sheet, as it opens from the front door in Arabic.
void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_logsheet_${DateTime.now().microsecondsSinceEpoch}.db';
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

  testWidgets('the sheet opens from the front door and records a session', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(visual.wrap(_Harness(state: state), state));
    await tester.pump(const Duration(milliseconds: 400));

    // The dashboard's quick action opens the sheet with the real clock; the
    // golden needs a fixed one so it does not change every minute.
    await tester.tap(find.text('افتح'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.text('كم دقيقة؟'), findsOneWidget);
    expect(find.text('سجّلها'), findsOneWidget);
    expect(find.text('سجّلها'), findsOneWidget);
    await expectLater(find.byType(Overlay).first, matchesGoldenFile('goldens/log_session_ar.png'));
  });
}

/// A stand-in for the front-door tile, with a fixed clock.
class _Harness extends ConsumerWidget {
  const _Harness({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => showLogSessionSheet(context, ref, state, now: DateTime(2026, 12, 17, 16, 30)),
          child: const Text('افتح'),
        ),
      ),
    );
  }
}
