import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/widgets/session_timer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The focus countdown and the session log behind it.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<AppDatabase> openDb(String tag) async {
    final path = '${Directory.systemTemp.path}/dayflow_${tag}_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });
    return db;
  }

  test('countdown starts at the chosen duration, counts down and finishes', () async {
    final timer = FocusCountdown(total: const Duration(minutes: 25));
    expect(timer.label, '25:00');
    expect(timer.progress, 0);
    var finished = false;
    timer.onFinished = () => finished = true;

    timer.setTotal(const Duration(milliseconds: 400));
    timer.start();
    expect(timer.running, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(finished, isTrue);
    expect(timer.running, isFalse);
    expect(timer.remaining.inMilliseconds, lessThanOrEqualTo(0));
    timer.dispose();
  });

  test('pause keeps the remainder and resume continues from it', () async {
    final timer = FocusCountdown(total: const Duration(milliseconds: 900));
    timer.start();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    timer.pause();
    final left = timer.remaining;
    expect(timer.running, isFalse);
    expect(left.inMilliseconds, lessThan(900));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(timer.remaining, left); // paused time does not count down
    timer.resume();
    expect(timer.running, isTrue);
    timer.cancel();
    expect(timer.remaining, const Duration(milliseconds: 900));
    timer.dispose();
  });

  test('a finished session is logged against its activity', () async {
    final db = await openDb('focuslog');
    final repo = Repository(db);
    final activity = (await repo.activities()).first;
    final today = dateKey(DateTime.now());

    await repo.logFocusSession(activityId: activity.id, minutes: 25, completed: true);
    await repo.logFocusSession(activityId: activity.id, minutes: 7, completed: false);

    final sessions = await repo.focusSessionsFor(today);
    expect(sessions.length, 2);
    expect(sessions.every((s) => s.activityId == activity.id), isTrue);
    expect(sessions.fold<int>(0, (sum, s) => sum + s.minutes), 32);
    expect(sessions.where((s) => s.completed).length, 1);
  });

  test('focus sessions travel in the backup', () async {
    final db = await openDb('focusbackup');
    final repo = Repository(db);
    final activity = (await repo.activities()).first;
    await repo.logFocusSession(activityId: activity.id, minutes: 25, completed: true);
    final json = await repo.exportJson();
    expect(json.contains('focus_sessions'), isTrue);
  });
}
