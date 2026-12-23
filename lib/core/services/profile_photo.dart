// Platform split: the real implementation is native; the web build gets a
// no-op stub so the same app code compiles in the browser.
export 'profile_photo_web.dart' if (dart.library.io) 'profile_photo_io.dart';
