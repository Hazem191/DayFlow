import '../state/app_store.dart';

/// Web build: there is no home-screen widget, so nothing is pushed anywhere.
class WidgetBridge {
  static const prefsKey = 'dayflow_widget_json';

  static Future<void> push(Map<String, Object?> snapshot) async {}

  static Map<String, Object?> snapshotFor(AppState state) => const {};

  static Future<void> pushFromState(AppState state) async {}

  static Future<void> refreshFromStorage() async {}
}
