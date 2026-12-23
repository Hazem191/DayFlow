import '../repo/repository.dart';

class BackupFileInfo {
  BackupFileInfo({required this.uri, required this.name, required this.modified, required this.size});
  final String uri;
  final String name;
  final DateTime modified;
  final int size;
}

abstract class BackupWriter {
  Future<String?> save(String name, String content);
  Future<List<BackupFileInfo>> list();
  Future<void> delete(String uri);
}

/// Web build: no shared folder to write to.
class AutoBackup {
  AutoBackup(this.repo, {BackupWriter? writer, DateTime Function()? clock});

  final Repository repo;

  static const int keep = 5;
  static const String lastRunKey = 'auto_backup_last';
  static const String lastNameKey = 'auto_backup_name';

  Future<BackupFileInfo?> runIfDue({bool force = false}) async => null;

  Future<BackupFileInfo?> latest() async => null;
}
