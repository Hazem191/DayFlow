import 'dart:convert';

import 'package:dayflow/core/services/focus_service.dart';
import 'package:dayflow/core/widgets/session_timer.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the app does with the state the Android foreground service reports.
void main() {
  test('service state parses what the native side writes', () {
    final raw = jsonEncode({
      'title': 'دراسة عميقة',
      'activityId': 7,
      'endAt': 1797160000000,
      'remaining': 900000,
      'paused': true,
      'breakMode': false,
    });
    final state = FocusServiceState.fromJson(raw)!;
    expect(state.title, 'دراسة عميقة');
    expect(state.activityId, 7);
    expect(state.paused, isTrue);
    expect(state.remainingMs, 900000);
    expect(state.endAt!.millisecondsSinceEpoch, 1797160000000);
  });

  test('an empty or broken state means nothing is running', () {
    expect(FocusServiceState.fromJson(null), isNull);
    expect(FocusServiceState.fromJson(''), isNull);
    expect(FocusServiceState.fromJson('not json'), isNull);
  });

  test('the countdown adopts the service remainder and its running flag', () {
    final timer = FocusCountdown(total: const Duration(minutes: 25));
    timer.syncTo(const Duration(minutes: 10), running: false);
    expect(timer.remaining, const Duration(minutes: 10));
    expect(timer.running, isFalse);

    timer.syncTo(const Duration(minutes: 4), running: true);
    expect(timer.running, isTrue);
    expect(timer.remaining.inMinutes, lessThanOrEqualTo(4));
    timer.dispose();
  });

  test('a finished or negative remainder stops the countdown cleanly', () {
    final timer = FocusCountdown(total: const Duration(minutes: 25));
    timer.syncTo(const Duration(seconds: -5), running: true);
    expect(timer.remaining, Duration.zero);
    expect(timer.running, isFalse);
    timer.dispose();
  });
}
