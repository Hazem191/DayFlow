import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/services/focus_records.dart';
import 'package:dayflow/core/services/focus_service.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/focus/focus_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Ending a session before its time is up must record what actually happened,
/// not throw the session away.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<AppDatabase> openDb(String tag) async {
    final path = '${Directory.systemTemp.path}/dayflow_early_${tag}_${DateTime.now().microsecondsSinceEpoch}.db';
    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });
    return db;
  }

  test('a session ended early is written with the minutes actually spent', () async {
    final db = await openDb('basic');
    final repo = Repository(db);
    final activity = (await repo.activities()).firstWhere((a) => a.category == 'study');

    // What the foreground service queues when it is stopped at 12 of 25 minutes.
    final written = await drainPendingFocusRecords(
      repo,
      source: () async => [
        PendingFocusRecord(
          activityId: activity.id,
          minutes: 12,
          completed: false,
          startedAt: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
      ],
    );

    expect(written, 1);
    final sessions = await repo.allFocusSessions();
    expect(sessions.length, 1);
    expect(sessions.single.minutes, 12);
    expect(sessions.single.completed, isFalse, reason: 'it was not the full session, and the record says so');

    final state = await loadAppState(repo);
    final today = DateTime.now();
    expect(FocusStats.minutesOn(sessions, today), 12);
    expect(state.activities.any((a) => a.id == activity.id), isTrue);
  });

  test('a session stopped under a minute writes nothing rather than a zero row', () async {
    final db = await openDb('tiny');
    final repo = Repository(db);
    final activity = (await repo.activities()).firstWhere((a) => a.category == 'study');
    final written = await drainPendingFocusRecords(
      repo,
      source: () async => [
        PendingFocusRecord(activityId: activity.id, minutes: 0, completed: false, startedAt: DateTime.now()),
      ],
    );
    expect(written, 0);
    expect((await repo.allFocusSessions()), isEmpty);
  });

  test('a session that runs to zero is recorded as a completed session with its full time', () async {
    final db = await openDb('zero');
    final repo = Repository(db);
    final activity = (await repo.activities()).firstWhere((a) => a.category == 'study');

    // What the foreground service queues when the clock reaches zero.
    final written = await drainPendingFocusRecords(
      repo,
      source: () async => [
        PendingFocusRecord(
          activityId: activity.id,
          minutes: 25,
          completed: true,
          startedAt: DateTime.now().subtract(const Duration(minutes: 25)),
        ),
      ],
    );

    expect(written, 1);
    final sessions = await repo.allFocusSessions();
    expect(sessions.single.minutes, 25);
    expect(sessions.single.completed, isTrue);
    expect(FocusStats.minutesOn(sessions, DateTime.now()), 25);

    // Draining twice must not double the record.
    final again = await drainPendingFocusRecords(repo, source: () async => const []);
    expect(again, 0);
    expect((await repo.allFocusSessions()).length, 1);
  });
}
