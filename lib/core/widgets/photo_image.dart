// Platform split for the profile photo: a real file on the device, nothing on
// the web, where the avatar falls back to initials.
export 'photo_image_web.dart' if (dart.library.io) 'photo_image_io.dart';
