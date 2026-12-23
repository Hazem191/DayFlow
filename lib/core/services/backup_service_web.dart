import '../repo/repository.dart';

/// Web build: files on disk are not available. The settings screen hides the
/// export and import tiles on the web; the repository still round-trips JSON.
class BackupService {
  BackupService(this.repo);

  final Repository repo;

  Future<String> exportToFile() async =>
      throw UnsupportedError('File export is not available on the web');

  Future<String?> pickBackupContents() async => null;

  Future<void> importFromString(String raw) => repo.importJson(raw);
}
