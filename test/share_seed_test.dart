import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The first run a stranger gets in the share build: a generic working day,
/// none of the product's personal defaults, and no name.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    AppDatabase.shareSeedForTests = true;
  });
  tearDownAll(() => AppDatabase.shareSeedForTests = false);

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

  test('the share seed is a generic day with no personal modules', () async {
    final db = await openDb('shareseed');
    final repo = Repository(db);
    final activities = await repo.activities();
    final categories = activities.map((a) => a.category).toSet();

    expect(activities.length, 11);
    expect(categories.contains('quran'), isFalse);
    expect(categories.contains('lecture'), isFalse);
    expect(categories.contains('gym'), isFalse);
    expect(activities.any((a) => a.title.contains('C#')) , isFalse);
    expect(activities.any((a) => a.title.contains('WorkFlow')), isFalse);
    expect(activities.map((a) => a.title), contains('Focused work or study'));
    expect(activities.map((a) => a.title), contains('Reading'));
  });

  test('the share seed has three neutral habits and no name', () async {
    final db = await openDb('shareseedhabits');
    final repo = Repository(db);
    final habits = await repo.habits();
    expect(habits.map((h) => h.key), containsAll(['reading', 'walking', 'study']));
    expect(habits.length, 3);
    final profile = await repo.profile();
    expect(profile.name, '');
    expect(profile.photoName, isNull);
  });

  test('the share seed still localises to Arabic', () async {
    final db = await openDb('shareseedar');
    final repo = Repository(db);
    await repo.localizeSeedToArabic();
    final titles = (await repo.activities()).map((a) => a.title).toList();
    expect(titles, contains('الاستيقاظ'));
    expect(titles, contains('عمل أو دراسة مركّزة'));
    expect(titles, contains('المراجعة اليومية'));
    expect(titles.any((t) => t.contains('Quran')), isFalse);
  });

  test('a normal build keeps its own default day', () async {
    AppDatabase.shareSeedForTests = false;
    final db = await openDb('normalseed');
    final repo = Repository(db);
    final activities = await repo.activities();
    expect(activities.length, 9);
    expect(activities.map((a) => a.category), contains('quran'));
    AppDatabase.shareSeedForTests = true;
  });
}
