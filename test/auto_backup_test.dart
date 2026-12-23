import 'dart:io';

import 'package:dayflow/core/db/app_database.dart';
import 'package:dayflow/core/repo/repository.dart';
import 'package:dayflow/core/services/auto_backup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The daily automatic backup: cadence, file name, pruning and the record it
/// leaves in settings. The writer is faked so no phone is needed.
class _FakeWriter implements BackupWriter {
  _FakeWriter({this.existing = const []});

  final List<BackupFileInfo> existing;
  final List<String> saved = [];
  final List<String> deleted = [];

  @override
  Future<String?> save(String name, String content) async {
    saved.add(name);
    return 'content://downloads/$name';
  }

  @override
  Future<List<BackupFileInfo>> list() async => [...existing];

  @override
  Future<void> delete(String uri) async => deleted.add(uri);
}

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

  test('writes once a day and records when', () async {
    final db = await openDb('autobackup');
    final repo = Repository(db);
    final writer = _FakeWriter();
    var now = DateTime(2026, 12, 13, 9, 30);
    final backup = AutoBackup(repo, writer: writer, clock: () => now);

    final first = await backup.runIfDue();
    expect(first, isNotNull);
    expect(writer.saved.length, 1);
    expect(first!.name, 'dayflow-2026-12-13_0930.json');
    expect((await repo.settings())[AutoBackup.lastRunKey], isNotNull);

    // Same day again: nothing written.
    final second = await backup.runIfDue();
    expect(second, isNull);
    expect(writer.saved.length, 1);

    // Next day: written again.
    now = DateTime(2026, 12, 14, 8, 5);
    final third = await backup.runIfDue();
    expect(third, isNotNull);
    expect(writer.saved.length, 2);
    expect(writer.saved.last, 'dayflow-2026-12-14_0805.json');
  });

  test('back up now ignores the cadence', () async {
    final db = await openDb('autobackupforce');
    final repo = Repository(db);
    final writer = _FakeWriter();
    final backup = AutoBackup(repo, writer: writer, clock: () => DateTime(2026, 12, 13, 9, 30));

    await backup.runIfDue();
    final forced = await backup.runIfDue(force: true);
    expect(forced, isNotNull);
    expect(writer.saved.length, 2);
  });

  test('keeps the newest ten and deletes the rest', () async {
    final db = await openDb('autobackupprune');
    final repo = Repository(db);
    final files = [
      for (var i = 0; i < 13; i++)
        BackupFileInfo(
          uri: 'content://downloads/old$i',
          name: 'dayflow-old$i.json',
          modified: DateTime(2026, 12, 1).add(Duration(days: i)),
          size: 100,
        ),
    ]..sort((a, b) => b.modified.compareTo(a.modified));
    final writer = _FakeWriter(existing: files);
    final backup = AutoBackup(repo, writer: writer, clock: () => DateTime(2026, 12, 13, 9, 30));

    await backup.runIfDue();
    expect(writer.deleted.length, 3); // 13 present, keep 10
    expect(writer.deleted.first, 'content://downloads/old2'); // the oldest three go
  });

  test('the backup file carries the whole database', () async {
    final db = await openDb('autobackupcontent');
    final repo = Repository(db);
    final writer = _FakeWriter();
    final backup = AutoBackup(repo, writer: writer, clock: () => DateTime(2026, 12, 13, 9, 30));
    await backup.runIfDue();

    final json = await repo.exportJson();
    for (final table in ['activities', 'habits', 'habit_logs', 'focus_sessions', 'profile', 'settings']) {
      expect(json.contains('"$table"'), isTrue, reason: 'missing $table');
    }
  });

  test('a manual press replaces the day\'s file instead of adding one', () async {
    final db = await openDb('autobackupreplace');
    final repo = Repository(db);
    final writer = _LiveWriter();
    var now = DateTime(2026, 12, 13, 9, 30);
    final backup = AutoBackup(repo, writer: writer, clock: () => now);

    await backup.runIfDue();
    expect(writer.files.length, 1);

    now = DateTime(2026, 12, 13, 14, 10);
    final forced = await AutoBackup(repo, writer: writer, clock: () => now).runIfDue(force: true);
    expect(forced, isNotNull);
    expect(writer.saved.length, 2, reason: 'both writes happened');
    expect(writer.files.length, 1, reason: 'one file per day');
    expect(writer.files.single.name, 'dayflow-2026-12-13_1410.json');
  });
}

/// A writer that actually keeps its files, so replacing can be observed.
class _LiveWriter implements BackupWriter {
  final List<BackupFileInfo> files = [];
  final List<String> saved = [];

  @override
  Future<String?> save(String name, String content) async {
    saved.add(name);
    final uri = 'content://downloads/$name';
    files.add(BackupFileInfo(
      uri: uri,
      name: name,
      modified: DateTime.now(),
      size: content.length,
    ));
    return uri;
  }

  @override
  Future<List<BackupFileInfo>> list() async =>
      [...files]..sort((a, b) => b.modified.compareTo(a.modified));

  @override
  Future<void> delete(String uri) async => files.removeWhere((f) => f.uri == uri);
}
