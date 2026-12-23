import 'dart:io';
import 'dart:typed_data';

import 'package:dayflow/app/theme/app_theme.dart';
import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/dashboard/dashboard_screen.dart';
import 'package:dayflow/features/my_day/my_day_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A genuinely fresh install that onboards in Arabic: the seeded day, the
/// reminders and the whole UI must come out in Arabic, RTL, on the first run.
class _StaticStore extends AppStore {
  _StaticStore(this.initial);

  final AppState initial;

  @override
  Future<AppState> build() async => initial;
}

Future<void> _loadFonts() async {
  final plex = FontLoader('PlexArabic');
  for (final f in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    plex.addFont(Future.value(await rootBundle.load(f)));
  }
  await plex.load();
  final iconFile = File('${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

Widget _app(Widget screen, AppState state) => ProviderScope(
      overrides: [appStoreProvider.overrideWith(() => _StaticStore(state))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(Brightness.dark),
        locale: const Locale('ar'),
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: screen,
      ),
    );

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await _loadFonts();
  });

  testWidgets('first run in Arabic produces an Arabic seeded day', (tester) async {
    // sqflite's isolate needs real async, so the database work runs in runAsync.
    late AppState state;
    late Directory dbDir;
    await tester.runAsync(() async {
      final path = '${Directory.systemTemp.path}/dayflow_firstrun_ar_${DateTime.now().microsecondsSinceEpoch}.db';
      dbDir = Directory(path);
      final db = await AppDatabase.open(path: path);
      final container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
      addTearDown(() async {
        container.dispose();
        await db.close();
        if (dbDir.existsSync()) dbDir.deleteSync();
      });

      final fresh = await container.read(appStoreProvider.future);
      expect(fresh.onboarded, isFalse, reason: 'this must be a fresh install');

      await container.read(appStoreProvider.notifier).completeOnboarding(
            locale: 'ar',
            theme: 'dark',
            wakeMin: 300,
            bedMin: 1320,
            studyTargetMin: 240,
            gymDays: {1, 3, 5, 6},
            habitEnabled: {for (final h in fresh.habits) h.id: true},
            notifications: false,
          );
      state = container.read(appStoreProvider).value!;
    });

    expect(state.isArabic, isTrue);

    // The seeded day must already be Arabic, not English inside an Arabic UI.
    final titles = state.activities.map((a) => a.title).toList();
    expect(titles, contains('الاستيقاظ'));
    expect(titles, contains('القرآن — جزء واحد'));
    expect(titles, contains('دراسة عميقة — دوت نت'));
    expect(titles, contains('القراءة'));
    expect(titles, contains('النوم'));
    expect(titles.any((t) => t == 'Wake up'), isFalse);
    expect(titles.any((t) => t == 'Religious lecture'), isFalse);

    // Descriptions too, which is what produced the RTL punctuation glitch.
    final quran = state.activities.firstWhere((a) => a.title == 'القرآن — جزء واحد');
    expect(quran.description, 'اقرأ جزءاً كاملاً.');
    final reading = state.activities.firstWhere((a) => a.title == 'القراءة');
    expect(reading.description, 'اقرأ كتابك الحالي.');

    // Reminders follow.
    expect(state.reminders.first.title, 'الاستيقاظ');
    expect(state.reminders.any((r) => r.title == 'Wake up'), isFalse);

    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const DashboardScreen(), state));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/first_run_ar_dashboard.png'));

    await tester.pumpWidget(_app(const MyDayScreen(), state));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/first_run_ar_my_day.png'));
  });
}
