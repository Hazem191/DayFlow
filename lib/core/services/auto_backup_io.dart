import 'dart:convert';

import 'package:flutter/services.dart';

import '../repo/repository.dart';

/// One backup file found in the shared DAYFLOW folder.
class BackupFileInfo {
  BackupFileInfo({required this.uri, required this.name, required this.modified, required this.size});

  final String uri;
  final String name;
  final DateTime modified;
  final int size;

  factory BackupFileInfo.fromMap(Map<String, Object?> m) => BackupFileInfo(
        uri: (m['uri'] as String?) ?? '',
        name: (m['name'] as String?) ?? '',
        modified: DateTime.fromMillisecondsSinceEpoch(((m['modified'] as num?) ?? 0).toInt()),
        size: ((m['size'] as num?) ?? 0).toInt(),
      );
}

/// Somewhere a backup can be written that survives the app being uninstalled.
abstract class BackupWriter {
  Future<String?> save(String name, String content);
  Future<List<BackupFileInfo>> list();
  Future<void> delete(String uri);
}

/// Writes through the native MediaStore channel into Downloads/DAYFLOW.
class MediaStoreBackupWriter implements BackupWriter {
  static const MethodChannel _channel = MethodChannel('com.dayflow.dayflow/backup');

  @override
  Future<String?> save(String name, String content) async {
    try {
      return await _channel.invokeMethod<String>('save', {'name': name, 'content': content});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<List<BackupFileInfo>> list() async {
    try {
      final raw = await _channel.invokeMethod<String>('list');
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final files = decoded
          .map((e) => BackupFileInfo.fromMap(Map<String, Object?>.from(e as Map)))
          .toList()
        ..sort((a, b) => b.modified.compareTo(a.modified));
      return files;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<void> delete(String uri) async {
    try {
      await _channel.invokeMethod<bool>('delete', {'uri': uri});
    } on PlatformException {
      // Nothing to do: the old copy stays, which is not harmful.
    } on MissingPluginException {
      // Same.
    }
  }
}

/// Daily automatic backup into a folder the person can find after uninstalling.
class AutoBackup {
  AutoBackup(this.repo, {BackupWriter? writer, DateTime Function()? clock})
      : writer = writer ?? MediaStoreBackupWriter(),
        _now = clock ?? DateTime.now;

  final Repository repo;
  final BackupWriter writer;
  final DateTime Function() _now;

  /// How many copies to keep in the folder: ten days of history.
  static const int keep = 10;
  static const String lastRunKey = 'auto_backup_last';
  static const String lastNameKey = 'auto_backup_name';

  static String _stamp(DateTime t) =>
      '${t.year}-${_two(t.month)}-${_two(t.day)}_${_two(t.hour)}${_two(t.minute)}';
  static String _two(int v) => v.toString().padLeft(2, '0');

  static String fileNameFor(DateTime t) => 'dayflow-${_stamp(t)}.json';

  /// Runs when the last automatic backup is from a previous day.
  /// [force] is the "backup now" button.
  Future<BackupFileInfo?> runIfDue({bool force = false}) async {
    final settings = await repo.settings();
    final last = DateTime.tryParse(settings[lastRunKey] ?? '');
    final now = _now();
    if (!force && last != null && _sameDay(last, now)) return null;

    final name = fileNameFor(now);
    // One file per day: a manual press replaces that day's copy instead of
    // spending a second slot on the same date.
    await _dropSameDay(now);
    final json = await repo.exportJson();
    final uri = await writer.save(name, json);
    if (uri == null) return null;

    await repo.setSetting(lastRunKey, now.toIso8601String());
    await repo.setSetting(lastNameKey, name);
    await _prune();
    return BackupFileInfo(uri: uri, name: name, modified: now, size: json.length);
  }

  /// Deletes any file already written for this calendar day.
  Future<void> _dropSameDay(DateTime day) async {
    final prefix = 'dayflow-${day.year}-${_two(day.month)}-${_two(day.day)}_';
    final files = await writer.list();
    for (final f in files) {
      if (f.name.startsWith(prefix)) {
        await writer.delete(f.uri);
      }
    }
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Keeps the newest [keep] files and deletes the rest.
  Future<void> _prune() async {
    final files = await writer.list();
    if (files.length <= keep) return;
    for (final f in files.skip(keep)) {
      await writer.delete(f.uri);
    }
  }

  /// The newest backup in the folder, or null when there is none.
  Future<BackupFileInfo?> latest() async {
    final files = await writer.list();
    return files.isEmpty ? null : files.first;
  }
}
