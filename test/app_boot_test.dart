import 'dart:io';

import 'package:dayflow/app/app.dart';
import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Exercises the real database, the real seed data and the real bootstrap
/// sequence against an in-memory SQLite database. This is the closest thing to
/// a launch test available without a device.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('database opens, seeds and loads through the store', () async {
    final path = '${Directory.systemTemp.path}/dayflow_test_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });

    final repo = Repository(db);
    final settings = await repo.settings();
    expect(settings['onboarded'], '0');
    expect(settings['locale'], 'en');

    final activities = await repo.activities();
    expect(activities.length, 11, reason: 'the seeded day is the neutral working day');
    expect(activities.first.title, 'Wake up');

    final habits = await repo.habits();
    expect(habits.length, 3);
    expect(habits.map((h) => h.key), containsAll(['reading', 'walking', 'study']));

    final subjects = await repo.subjects();
    expect(subjects.length, 1);
    final topics = await repo.topics();
    expect(topics.length, 3);

    final categories = await repo.categories();
    expect(categories.length, 7);

    final reminders = await repo.reminders();
    expect(reminders.length, 2);
  });

  test('writing and reading back every module works', () async {
    final path = '${Directory.systemTemp.path}/dayflow_rw_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });
    final repo = Repository(db);
    final today = dateKey(DateTime.now());

    // activity log
    final activities = await repo.activities();
    await repo.upsertActivityLog(ActivityLog(
      id: 0,
      activityId: activities.first.id,
      date: today,
      status: ActivityStatus.completed,
      minutesDone: 30,
    ));
    final logs = await repo.activityLogsFor(today);
    expect(logs[activities.first.id]?.status, ActivityStatus.completed);
    // upsert must not duplicate
    await repo.upsertActivityLog(ActivityLog(
      id: 0,
      activityId: activities.first.id,
      date: today,
      status: ActivityStatus.skipped,
    ));
    final logs2 = await repo.activityLogsFor(today);
    expect(logs2.length, 1);
    expect(logs2[activities.first.id]?.status, ActivityStatus.skipped);

    // habit log
    final habits = await repo.habits();
    await repo.upsertHabitLog(habits.first.id, today, 0.5);
    await repo.upsertHabitLog(habits.first.id, today, 0.75);
    final habitLogs = await repo.habitLogsBetween(today, today);
    expect(habitLogs.length, 1);
    expect(habitLogs.first.value, 0.75);

    // quran + lecture + gym + sleep + review + task
    await repo.upsertQuranLog(QuranLog(id: 0, date: today, juz: 1, completed: true, startTime: '330', endTime: '390'));
    final quran = await repo.quranLogsBetween(today, today);
    expect(quran.single.completed, isTrue);

    final lectureId = await repo.insertLectureSession({'date': today, 'title': 'Seerah', 'minutes': 45, 'started_at': DateTime.now().toIso8601String()});
    await repo.updateLectureSession(lectureId, {'minutes': 50, 'ended_at': DateTime.now().toIso8601String()});
    expect((await repo.lectureSessionsBetween(today, today)).single.minutes, 50);

    final workoutId = await repo.insertWorkoutSession({'date': today, 'type': 'Push', 'minutes': 0, 'started_at': DateTime.now().toIso8601String()});
    await repo.updateWorkoutSession(workoutId, {'minutes': 55});
    expect((await repo.workoutSessionsBetween(today, today)).single.minutes, 55);

    await repo.upsertSleepLog(SleepLog(id: 0, date: today, bedMin: 1380, wakeMin: 360));
    expect((await repo.sleepLogsBetween(today, today)).single.minutes, 420);

    await repo.upsertReview(DailyReview(id: 0, date: today, productivity: 4, accomplished: 'Shipped a module'));
    expect((await repo.reviewsBetween(today, today)).single.productivity, 4);

    await repo.insertTask(Task(id: 0, title: 'Renew gym membership', createdDate: today, dueDate: today));
    expect((await repo.tasks()).length, 1);

    // reading
    final bookId = await repo.insertBook(Book(id: 0, title: 'Clean Architecture', totalPages: 432, currentPage: 0, startDate: today));
    await repo.insertReadingSession(ReadingSession(id: 0, bookId: bookId, date: today, pages: 20, minutes: 30));
    expect((await repo.readingSessionsBetween(today, today)).single.pages, 20);
  });

  test('backup export/import round-trips and rejects junk', () async {
    final path = '${Directory.systemTemp.path}/dayflow_bk_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });
    final repo = Repository(db);
    final today = dateKey(DateTime.now());
    await repo.insertTask(Task(id: 0, title: 'Backup me', createdDate: today));
    final json = await repo.exportJson();
    expect(json, contains('DAYFLOW'));
    expect(json, contains('Backup me'));

    // wipe, then restore
    await db.db.delete('tasks');
    expect((await repo.tasks()).isEmpty, isTrue);
    await repo.importJson(json);
    expect((await repo.tasks()).single.title, 'Backup me');

    // junk must be rejected without touching data
    await expectLater(repo.importJson('not json at all'), throwsFormatException);
    await expectLater(repo.importJson('{"app":"OTHER"}'), throwsFormatException);
    expect((await repo.tasks()).single.title, 'Backup me');
  });

  test('Arabic onboarding localises the seeded day', () async {
    final path = '${Directory.systemTemp.path}/dayflow_ar_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });
    final repo = Repository(db);
    await repo.localizeSeedToArabic();
    final activities = await repo.activities();
    expect(activities.first.title, 'الاستيقاظ');
    expect(activities.any((a) => a.title == 'Wake up'), isFalse);
    final reminders = await repo.reminders();
    expect(reminders.first.title, 'الاستيقاظ');
  });

  test('the store loads and onboarding writes through the real database', () async {
    final path = '${Directory.systemTemp.path}/dayflow_store_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    final container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    addTearDown(() async {
      container.dispose();
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });

    final loaded = await container.read(appStoreProvider.future);
    expect(loaded.onboarded, isFalse);
    expect(loaded.activities.length, 9);
    expect(loaded.habits.length, 5);
    expect(loaded.categories.length, 10);
    expect(loaded.progressActivities, isNotEmpty);
    expect(loaded.todayKey, dateKey(DateTime.now()));

    final store = container.read(appStoreProvider.notifier);
    await store.completeOnboarding(
      locale: 'ar',
      theme: 'dark',
      wakeMin: 285,
      bedMin: 1350,
      studyTargetMin: 300,
      gymDays: {1, 3, 5},
      habitEnabled: {for (final h in loaded.habits) h.id: true},
      notifications: false,
    );

    final after = container.read(appStoreProvider).value!;
    expect(after.onboarded, isTrue);
    expect(after.isArabic, isTrue);
    expect(after.wakeMin, 285);
    expect(after.gymDays, {1, 3, 5});
    expect(after.studyTargetMin, 300);
    // Arabic onboarding localises the seeded day.
    expect(after.activities.any((a) => a.title == 'الاستيقاظ'), isTrue);

    // A real mutation round-trip.
    final activity = after.progressActivities.first;
    await store.setActivityStatus(activity, ActivityStatus.completed);
    expect(container.read(appStoreProvider).value!.statusOf(activity.id), ActivityStatus.completed);

    final habit = container.read(appStoreProvider).value!.habits.first;
    await store.setHabitValue(habit, habit.target);
    expect(container.read(appStoreProvider).value!.habitRatio(habit), 1.0);
  });
}
