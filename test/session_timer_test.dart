import 'package:dayflow/core/widgets/session_timer.dart';
import 'package:flutter_test/flutter_test.dart';

/// A timer that resets when the app is left is the defect he has reported three
/// times. These tests pin the behaviour: the clock counts real elapsed time and
/// comes back where it was.
void main() {
  test('a running clock counts wall-clock time, not ticks', () async {
    final timer = SessionTimer(kind: 'study');
    timer.start();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(timer.elapsed.inMilliseconds, greaterThanOrEqualTo(20));
    timer.dispose();
  });

  test('a snapshot of a running clock restores the time already spent', () {
    final timer = SessionTimer(kind: 'study');
    // Saved ninety seconds ago and still running.
    final snap = TimerSnapshot(
      running: true,
      accumulatedMs: 0,
      startedAtMs: DateTime.now().subtract(const Duration(seconds: 90)).millisecondsSinceEpoch,
      refId: 42,
    );
    timer.restore(snap);
    expect(timer.running, isTrue);
    expect(timer.elapsed.inSeconds, inInclusiveRange(89, 92));
    expect(timer.refId, 42);

    // What is written next carries the same start, so a second relaunch keeps going.
    final again = timer.snapshot();
    expect(again.startedAtMs, snap.startedAtMs);
    expect(again.refId, 42);
    timer.dispose();
  });

  test('a paused clock restores its exact accumulated time', () {
    final timer = SessionTimer(kind: 'lecture');
    timer.restore(const TimerSnapshot(running: false, accumulatedMs: 125000));
    expect(timer.running, isFalse);
    expect(timer.elapsed, const Duration(milliseconds: 125000));
    timer.dispose();
  });

  test('pausing writes the accumulated time and stopping clears the row', () {
    final saved = <TimerSnapshot>[];
    final timer = SessionTimer(kind: 'gym')..onPersist = (s) async => saved.add(s);
    timer.restore(const TimerSnapshot(running: false, accumulatedMs: 60000, refId: 7));
    timer.start();
    expect(saved.last.running, isTrue);
    timer.pause();
    expect(saved.last.running, isFalse);
    expect(saved.last.accumulatedMs, greaterThanOrEqualTo(60000));
    timer.reset();
    expect(saved.last.accumulatedMs, 0);
    expect(saved.last.refId, isNull);
    timer.dispose();
  });

  test('a clock from the future (device clock change) never goes negative', () {
    final timer = SessionTimer(kind: 'study');
    timer.restore(TimerSnapshot(
      running: true,
      accumulatedMs: 0,
      startedAtMs: DateTime.now().add(const Duration(minutes: 5)).millisecondsSinceEpoch,
    ));
    expect(timer.elapsed.inSeconds, lessThan(2));
    timer.dispose();
  });
}
