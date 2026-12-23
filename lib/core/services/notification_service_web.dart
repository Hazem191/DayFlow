import '../models/models.dart';

/// Web build: browsers cannot schedule local notifications the way Android can,
/// so every call is a no-op. The UI hides the reminder controls on the web.
Future<void> notificationActionBackground(dynamic response) async {}

class NotificationService {
  static final NotificationService instance = NotificationService._();

  NotificationService._();

  bool get permissionGranted => false;
  bool get exactAlarmsAllowed => false;

  Future<void> init() async {}
  Future<bool> refreshPermission() async => false;
  Future<bool> requestPermission() async => false;
  Future<bool> requestExactAlarms() async => false;
  Future<void> cancelAll() async {}
  Future<void> syncReminders(List<Reminder> reminders, {required bool arabic}) async {}
  Future<void> showNow(int id, String title, String body) async {}
  Future<void> scheduleFocusEnd({required DateTime when, required String title, required String body, bool sound = true}) async {}
  Future<void> cancelFocusEnd() async {}
  Future<bool> showFocusSoundTest({bool sound = true}) async => false;
}
