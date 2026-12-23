/// Web build: photos are not copied to a device folder. The avatar falls back
/// to initials or the generic icon, exactly as it does with no photo.
class ProfilePhoto {
  static const String folder = 'profile';

  static Future<String?> pathFor(String? name) async => null;

  static Future<String?> pick() async => null;

  static Future<void> clear() async {}
}
