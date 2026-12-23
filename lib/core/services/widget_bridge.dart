// Platform split: the real implementation is native; the web build gets a
// no-op stub so the same app code compiles in the browser.
export 'widget_bridge_web.dart' if (dart.library.io) 'widget_bridge_io.dart';
