// Platform split: the real implementation is native; the web build gets a
// no-op stub so the same app code compiles in the browser.
export 'notification_service_web.dart' if (dart.library.io) 'notification_service_io.dart';
