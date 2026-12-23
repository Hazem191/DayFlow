// Platform split: the real implementation is native; the web build gets a
// no-op stub so the same app code compiles in the browser.
export 'background_sync_web.dart' if (dart.library.io) 'background_sync_io.dart';
