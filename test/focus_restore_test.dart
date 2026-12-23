import 'dart:convert';
import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/services/focus_records.dart';
import 'package:dayflow/core/services/focus_service.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/focus/focus_restore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';


/// The two device bugs from 1.6.1: a running session has to come back into the
/// screen after the app is closed, and a session that ends while the app is not
/// running has to be recorded.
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

  test('sessions the service ended are written, junk is skipped', () async {
    final db = await openDb('drain');
    final repo = Repository(db);
    final activity = (await repo.activities()).first;
    final written = await drainPendingFocusRecords(
      repo,
      source: () async => [
        PendingFocusRecord(
          activityId: activity.id,
          minutes: 25,
          completed: true,
          startedAt: DateTime.now().subtract(const Duration(minutes: 25)),
        ),
        PendingFocusRecord(
          activityId: activity.id,
          minutes: 7,
          completed: false,
          startedAt: DateTime.now().subtract(const Duration(minutes: 7)),
        ),
        // Nothing to record: no task, or no minutes.
        PendingFocusRecord(activityId: 0, minutes: 30, completed: true, startedAt: DateTime.now()),
        PendingFocusRecord(activityId: activity.id, minutes: 0, completed: true, startedAt: DateTime.now()),
      ],
    );
    expect(written, 2);
    final rows = await repo.focusSessionsFor(dateKey(DateTime.now()));
    expect(rows.length, 2);
    expect(rows.fold<int>(0, (sum, r) => sum + r.minutes), 32);
    expect(rows.where((r) => r.completed).length, 1);
  });

  test('the service state maps back to the task and its remaining time', () {
    final activity = Activity(
      id: 7,
      title: 'مراجعة دوت نت',
      category: 'study',
      startMin: 600,
      durationMin: 60,
      createdDate: '2026-12-01',
    );
    final running = FocusServiceState(
      title: activity.title,
      activityId: 7,
      endAt: DateTime.now().add(const Duration(minutes: 18)),
      remainingMs: 18 * 60 * 1000,
      paused: false,
      breakMode: false,
    );
    final restored = RestoredFocus.from(running, [activity])!;
    expect(restored.activity.title, 'مراجعة دوت نت');
    expect(restored.running, isTrue);
    expect(restored.remaining.inMinutes, inInclusiveRange(17, 18));

    final paused = FocusServiceState(
      title: activity.title,
      activityId: 7,
      endAt: null,
      remainingMs: 5 * 60 * 1000,
      paused: true,
      breakMode: false,
    );
    final fromPaused = RestoredFocus.from(paused, [activity])!;
    expect(fromPaused.running, isFalse);
    expect(fromPaused.remaining, const Duration(minutes: 5));

    // The task itself can vanish mid-session; the session still restores under
    // the name the service kept.
    final orphan = RestoredFocus.from(running, const [])!;
    expect(orphan.activity.title, 'مراجعة دوت نت');
    expect(orphan.running, isTrue);
    final expired = FocusServiceState(
      title: '',
      activityId: 7,
      endAt: DateTime.now().subtract(const Duration(minutes: 1)),
      remainingMs: 0,
      paused: false,
      breakMode: false,
    );
    expect(RestoredFocus.from(expired, [activity]), isNull);
    expect(RestoredFocus.from(null, [activity]), isNull);
  });
}
