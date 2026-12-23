import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Creating, editing and deleting a habit the person wrote, against the real
/// SQLite database, plus the guarantees the rest of the app relies on.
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

  Habit sample({String key = 'custom_1', String ar = 'قراءة صفحة', String en = 'One page', double target = 20}) =>
      Habit(
        id: 0,
        key: key,
        nameAr: ar,
        nameEn: en,
        type: HabitType.quantity,
        target: target,
        unitAr: 'صفحة',
        unitEn: 'pages',
        icon: 'read',
        color: 0xFF3EC8C0,
        weekdays: '1,2,3,4,5',
      );

  test('a new habit is stored with both names, type, target and days', () async {
    final db = await openDb('habitcreate');
    final repo = Repository(db);
    final before = (await repo.habits()).length;

    final id = await repo.createHabit(sample());
    final habits = await repo.habits();
    expect(habits.length, before + 1);

    final created = habits.firstWhere((h) => h.id == id);
    expect(created.nameAr, 'قراءة صفحة');
    expect(created.nameEn, 'One page');
    expect(created.type, HabitType.quantity);
    expect(created.target, 20);
    expect(created.unitAr, 'صفحة');
    expect(created.icon, 'read');
    expect(created.color, 0xFF3EC8C0);
    expect(created.weekdaySet, {1, 2, 3, 4, 5});
    expect(created.enabled, isTrue);
    expect(created.paused, isFalse);
  });

  test('editing keeps the key, the history and the pause state', () async {
    final db = await openDb('habitedit');
    final repo = Repository(db);
    final id = await repo.createHabit(sample());
    final today = dateKey(DateTime.now());
    await repo.upsertHabitLog(id, today, 7);

    final created = (await repo.habits()).firstWhere((h) => h.id == id);
    await repo.updateHabit(created.copyWith(
      nameAr: 'قراءة عشر صفحات',
      target: 10,
      color: 0xFFE86FA6,
      paused: true,
      weekdays: '6,7',
    ));

    final edited = (await repo.habits()).firstWhere((h) => h.id == id);
    expect(edited.key, created.key);
    expect(edited.nameAr, 'قراءة عشر صفحات');
    expect(edited.target, 10);
    expect(edited.color, 0xFFE86FA6);
    expect(edited.paused, isTrue);
    expect(edited.weekdaySet, {6, 7});
    // The log written before the edit is untouched.
    final logs = await repo.habitLogsBetween(today, today);
    expect(logs.firstWhere((l) => l.habitId == id).value, 7);
    // A paused habit no longer counts as applying today.
    expect(edited.appliesOn(DateTime.now()), isFalse);
  });

  test('deleting removes the habit and its logs, and leaves the others alone', () async {
    final db = await openDb('habitdelete');
    final repo = Repository(db);
    final id = await repo.createHabit(sample(key: 'custom_del'));
    final other = (await repo.habits()).firstWhere((h) => h.key == 'quran');
    final today = dateKey(DateTime.now());
    await repo.upsertHabitLog(id, today, 5);
    await repo.upsertHabitLog(other.id, today, 1);

    await repo.deleteHabit(id);

    final habits = await repo.habits();
    expect(habits.any((h) => h.id == id), isFalse);
    expect(habits.any((h) => h.id == other.id), isTrue);
    final logs = await repo.habitLogsBetween(today, today);
    expect(logs.any((l) => l.habitId == id), isFalse);
    expect(logs.any((l) => l.habitId == other.id), isTrue);
  });

  test('a new habit survives the backup export and import round trip', () async {
    final db = await openDb('habitbackup');
    final repo = Repository(db);
    await repo.createHabit(sample(key: 'custom_backup', ar: 'مشي', en: 'Walk'));
    final json = await repo.exportJson();
    expect(json.contains('custom_backup'), isTrue);

    final id = (await repo.habits()).firstWhere((h) => h.key == 'custom_backup').id;
    await repo.deleteHabit(id);
    expect((await repo.habits()).any((h) => h.key == 'custom_backup'), isFalse);

    await repo.importJson(json);
    expect((await repo.habits()).any((h) => h.key == 'custom_backup'), isTrue);
  });
}
