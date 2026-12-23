// Platform split: on a phone this writes into the shared Downloads folder
// through MediaStore; on the web there is no such folder.
export 'auto_backup_web.dart' if (dart.library.io) 'auto_backup_io.dart';
