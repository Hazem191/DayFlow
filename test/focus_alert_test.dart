import 'package:dayflow/core/services/focus_alert.dart';
import 'package:flutter_test/flutter_test.dart';

/// The end-of-session sound is on unless the person turned it off.
void main() {
  test('sound is on by default and when explicitly enabled', () {
    expect(focusSoundEnabled(const {}), isTrue);
    expect(focusSoundEnabled(const {'focus_sound': '1'}), isTrue);
    expect(focusSoundEnabled(const {'locale': 'ar'}), isTrue);
  });

  test('only the explicit off value silences it', () {
    expect(focusSoundEnabled(const {'focus_sound': '0'}), isFalse);
  });
}
