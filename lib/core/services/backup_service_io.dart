import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../repo/repository.dart';

/// JSON backup and restore through real files on the device.
class BackupService {
  BackupService(this.repo);

  final Repository repo;

  Future<String> exportToFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) await backupDir.create(recursive: true);
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final file = File(p.join(backupDir.path, 'dayflow-$stamp.json'));
    await file.writeAsString(await repo.exportJson(), flush: true);
    return file.path;
  }

  /// Returns null when the user cancels the picker.
  Future<String?> pickBackupContents() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final f = result.files.first;
    if (f.bytes != null) return String.fromCharCodes(f.bytes!);
    if (f.path != null) return File(f.path!).readAsString();
    return null;
  }

  Future<void> importFromString(String raw) => repo.importJson(raw);
}
