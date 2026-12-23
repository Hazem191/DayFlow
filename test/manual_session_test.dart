import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Work he did away from the app has to land in the day and the totals, once,
/// and without touching a timed session of the same work.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<AppDatabase> openDb(String tag) async {
    final path = '${Directory.systemTemp.path}/dayflow_manual_${tag}_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });
    return db;
  }

  test('a manual entry lands in the day block and in the study totals', () async {
    final db = await openDb('basic');
    final repo = Repository(db);
    final study = (await repo.activities()).firstWhere((a) => a.category == 'study');

    await repo.logManualSession(activity: study, minutes: 40, at: DateTime.now());

    final today = dateKey(DateTime.now());
    final logs = await repo.activityLogsFor(today);
    expect(logs[study.id]!.minutesDone, 40);
    expect(logs[study.id]!.status, ActivityStatus.completed);

    final state = await loadAppState(repo);
    expect(state.studyMinutesToday, 40, reason: 'the totals must see it without another action');
  });

  test('a second entry adds to the block instead of replacing it', () async {
    final db = await openDb('twice');
    final repo = Repository(db);
    final study = (await repo.activities()).firstWhere((a) => a.category == 'study');
    await repo.logManualSession(activity: study, minutes: 25, at: DateTime.now());
    await repo.logManualSession(activity: study, minutes: 20, at: DateTime.now());
    final logs = await repo.activityLogsFor(dateKey(DateTime.now()));
    expect(logs[study.id]!.minutesDone, 45);
    final state = await loadAppState(repo);
    expect(state.studyMinutesToday, 45);
    expect(state.studySessions.where((s) => s.minutes > 0).length, 2, reason: 'two sessions, both visible as what they are');
  });

  test('a timed session and a manual entry for the same block both count, once each', () async {
    final db = await openDb('mixed');
    final repo = Repository(db);
    final study = (await repo.activities()).firstWhere((a) => a.category == 'study');

    final id = await repo.insertStudySession(StudySession(
      id: 0,
      date: dateKey(DateTime.now()),
      minutes: 0,
      startedAt: DateTime.now().toIso8601String(),
    ));
    await repo.updateStudySession(StudySession(id: id, date: dateKey(DateTime.now()), minutes: 30));

    await repo.logManualSession(activity: study, minutes: 20, at: DateTime.now());

    final state = await loadAppState(repo);
    expect(state.studyMinutesToday, 50);
    final logs = await repo.activityLogsFor(dateKey(DateTime.now()));
    expect(logs[study.id]!.minutesDone, 20, reason: 'the timed session did not write a block log, so nothing doubles');
  });

  test('a gym entry creates a workout session and an activity block', () async {
    final db = await openDb('gym');
    final repo = Repository(db);
    final gym = (await repo.activities()).firstWhere((a) => a.category == 'gym');
    await repo.logManualSession(activity: gym, minutes: 45, at: DateTime.now());
    final today = dateKey(DateTime.now());
    expect((await repo.workoutSessionsBetween(today, today)).single.minutes, 45);
    expect((await repo.activityLogsFor(today))[gym.id]!.minutesDone, 45);
    final state = await loadAppState(repo);
    expect(state.gymMinutesToday, 45);
  });
}
