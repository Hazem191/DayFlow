import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stores the profile photo inside the app's own documents folder, so it
/// survives a backup/restore and never leaves the device.
class ProfilePhoto {
  static const String folder = 'profile';

  static Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, folder));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// Resolves the stored file name to an absolute path, or null when missing.
  static Future<String?> pathFor(String? name) async {
    if (name == null || name.isEmpty) return null;
    final dir = await _dir();
    final file = File(p.join(dir.path, name));
    return file.existsSync() ? file.path : null;
  }

  /// Opens the gallery picker, copies the chosen image into the app folder and
  /// returns its stored file name. Returns null when the person cancels.
  static Future<String?> pick() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: false);
    final source = result?.files.single.path;
    if (source == null) return null;
    final ext = p.extension(source).isEmpty ? '.jpg' : p.extension(source).toLowerCase();
    final name = 'avatar$ext';
    final dir = await _dir();
    final target = File(p.join(dir.path, name));
    await File(source).copy(target.path);
    return name;
  }

  /// Removes every stored avatar.
  static Future<void> clear() async {
    final dir = await _dir();
    if (!dir.existsSync()) return;
    for (final f in dir.listSync()) {
      if (f is File) f.deleteSync();
    }
  }
}
