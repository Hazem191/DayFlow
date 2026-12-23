import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The local profile and the per-person onboarding choices, against the real
/// SQLite database: schema v4, the module filtering and the factory reset.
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

  test('schema v5 ships a profile row and an empty name', () async {
    final db = await openDb('profile');
    final repo = Repository(db);
    final p = await repo.profile();
    expect(AppDatabase.schemaVersion, 5);
    expect(p.name, '');
    expect(p.photoName, isNull);
  });

  test('saving the profile writes it back', () async {
    final db = await openDb('profilesave');
    final repo = Repository(db);
    await repo.saveProfile(const Profile(name: 'Sam', photoName: 'avatar.png'));
    final p = await repo.profile();
    expect(p.name, 'Sam');
    expect(p.photoName, 'avatar.png');
    expect(p.initials, 'H');
    expect(const Profile(name: 'Sample User').initials, 'SU');
  });

  test('upgrading a v3 database adds the profile table and keeps activities', () async {
    final path = '${Directory.systemTemp.path}/dayflow_upgrade_${DateTime.now().microsecondsSinceEpoch}.db';
    final raw = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (d, v) async {
          await d.execute('CREATE TABLE activities (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL)');
          await d.execute("INSERT INTO activities (title) VALUES ('Gym session')");
        },
      ),
    );
    await raw.close();

    final db = await AppDatabase.open(path: path);
    addTearDown(() async {
      await db.close();
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    });

    final rows = await db.db.query('activities');
    expect(rows.single['title'], 'Gym session', reason: 'an upgrade must not reseed or wipe the day');
    final p = await Repository(db).profile();
    expect(p.name, '');
  });

  test('a person who skips the gym never gets a gym block', () async {
    final db = await openDb('modules');
    final repo = Repository(db);
    await repo.applyModules({'quran', 'study', 'reading', 'work', 'sleep'});

    final activities = await repo.activities();
    expect(activities.where((a) => a.category == 'gym'), isEmpty);
    expect(activities.where((a) => a.category == 'lecture'), isEmpty);
    expect(activities.where((a) => a.category == 'quran'), isNotEmpty);
    expect(activities.where((a) => a.category == 'study'), isNotEmpty);

    final reminders = await repo.reminders();
    expect(reminders.where((r) => r.title == 'Gym session'), isEmpty);
    expect(reminders.where((r) => r.title == 'Religious lecture'), isEmpty);

    final habits = await repo.habits();
    expect(habits.firstWhere((h) => h.key == 'gym').enabled, isFalse);
    expect(habits.firstWhere((h) => h.key == 'quran').enabled, isTrue);
  });

  test('start empty keeps only the bare minimum', () async {
    final db = await openDb('empty');
    final repo = Repository(db);
    await repo.applyModules(const {}, startEmpty: true);

    final activities = await repo.activities();
    expect(activities.map((a) => a.title).toSet(), {'Wake up', 'Daily review'});

    final habits = await repo.habits();
    expect(habits.every((h) => !h.enabled), isTrue);

    final reminders = await repo.reminders();
    expect(reminders.where((r) => r.kind == 'activity'), isEmpty);
    expect(reminders.any((r) => r.kind == 'wake'), isTrue);
  });

  test('start fresh restores the defaults and clears the profile', () async {
    final db = await openDb('fresh');
    final repo = Repository(db);
    await repo.saveProfile(const Profile(name: 'Someone', photoName: 'avatar.png'));
    await repo.applyModules(const {}, startEmpty: true);

    await repo.resetToFactory();

    expect((await repo.activities()).length, 9);
    expect((await repo.profile()).name, '');
    expect((await repo.habits()).length, 5);
    expect((await repo.settings())['onboarded'], '0');
  });

  test('the profile survives a backup round trip', () async {
    final db = await openDb('backup');
    final repo = Repository(db);
    await repo.saveProfile(const Profile(name: 'Sam', photoName: 'avatar.png'));

    final dump = await repo.exportJson();
    await repo.saveProfile(const Profile(name: 'Changed'));
    await repo.importJson(dump);

    final restored = await repo.profile();
    expect(restored.name, 'Sam');
    expect(restored.photoName, 'avatar.png');
  });
}
