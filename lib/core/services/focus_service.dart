// Platform split: on Android a foreground service keeps the session alive and
// visible; the web has no such thing.
export 'focus_service_web.dart' if (dart.library.io) 'focus_service_io.dart';
