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

/// Neutral demo screens for the public announcement image.
///
/// A fresh database seeded with a generic working day and nothing personal: no
/// Quran, no religious lectures, no gym, no named project. Arabic UI, dark theme,
/// empty profile so the avatar falls back to the generic person icon.
void main() {
  late AppState state;

  const demo = <List<Object?>>[
    ['الاستيقاظ', 'الماء، بعض الحركة، وبداية هادئة.', 'personal', 360, 30, 1],
    ['جلسة عمل مركّزة', 'مهمة واحدة، بدون مقاطعة.', 'work', 390, 120, 1],
    ['إفطار', 'على مهل، بعيداً عن الشاشات.', 'break', 510, 30, 0],
    ['متابعة العمل', 'إنهاء ما بدأته في الجلسة الأولى.', 'work', 540, 90, 0],
    ['استراحة قصيرة', 'قف، تمدد، واشرب ماء.', 'break', 630, 15, 0],
    ['جلسة دراسة', 'موضوع واحد فقط.', 'study', 645, 90, 0],
    ['الغداء والراحة', 'كل، امشِ، وجدّد طاقتك.', 'break', 735, 60, 0],
    ['مهام شخصية', 'مشاوير وأمور إدارية.', 'personal', 795, 45, 0],
    ['قراءة', 'اقرأ كتابك الحالي.', 'reading', 870, 45, 0],
    ['مراجعة اليوم', 'إغلاق اليوم في دقيقتين.', 'personal', 1230, 15, 0],
    ['النوم', 'وقت النوم المستهدف.', 'sleep', 1350, 480, 1],
  ];

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await visual.loadFontsForTests();

    final path = '${Directory.systemTemp.path}/dayflow_demo_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    final repo = Repository(db);
    final today = dateKey(DateTime.now());

    await repo.setSetting('locale', 'ar');
    await repo.setSetting('theme', 'dark');
    await repo.setSetting('wake_min', '360');
    await repo.setSetting('bed_min', '1350');
    await repo.setSetting('study_target_min', '90');
    await repo.setSetting('reading_goal', '20');
    await repo.setSetting('gym_days', '');
    await repo.setSetting('notifications', '1');
    await repo.setSetting('plan_start', today);

    // A generic working day replaces the seeded lifestyle completely.
    for (final a in await repo.activities()) {
      await repo.deleteActivity(a.id);
    }
    final ids = <String, int>{};
    for (final a in demo) {
      final id = await repo.insertActivity(Activity(
        id: 0,
        title: a[0] as String,
        description: a[1] as String,
        category: a[2] as String,
        startMin: a[3] as int,
        durationMin: a[4] as int,
        createdDate: today,
        isFixed: (a[5] as int) == 1,
        recurrence: Recurrence.daily,
      ));
      ids[a[0] as String] = id;
    }
    // A few done, so the demo looks like a day in progress rather than empty.
    for (final title in ['الاستيقاظ', 'جلسة عمل مركّزة', 'إفطار']) {
      await repo.upsertActivityLog(ActivityLog(
        id: 0,
        activityId: ids[title]!,
        date: today,
        status: ActivityStatus.completed,
        minutesDone: demo.firstWhere((a) => a[0] == title)[4] as int,
      ));
    }

    // No personal modules, no habits, no profile name.
    for (final h in await repo.habits()) {
      await repo.updateHabit(h.copyWith(enabled: false));
    }
    await repo.saveProfile(const Profile());

    state = await loadAppState(repo);
    await db.close();
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  });

  testWidgets('story demo: dashboard', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const DashboardScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/story_demo_dashboard.png'));
  });

  testWidgets('story demo: my day', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const MyDayScreen(), state));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/story_demo_my_day.png'));
  });
}
