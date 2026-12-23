import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// A saved stopwatch: everything needed to put the same clock back on screen
/// after the app was closed.
class TimerSnapshot {
  const TimerSnapshot({
    required this.running,
    required this.accumulatedMs,
    this.startedAtMs,
    this.refId,
    this.extra = const {},
  });

  final bool running;
  final int accumulatedMs;
  final int? startedAtMs;
  final int? refId;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {
        'running': running,
        'accumulatedMs': accumulatedMs,
        'startedAtMs': startedAtMs,
        'refId': refId,
        'extra': extra,
      };

  static TimerSnapshot fromJson(Map<String, Object?> j) => TimerSnapshot(
        running: j['running'] == true,
        accumulatedMs: (j['accumulatedMs'] as num?)?.toInt() ?? 0,
        startedAtMs: (j['startedAtMs'] as num?)?.toInt(),
        refId: (j['refId'] as num?)?.toInt(),
        extra: (j['extra'] as Map?)?.cast<String, Object?>() ?? const {},
      );
}

/// Small stopwatch that survives pauses and reports elapsed time to its parent.
///
/// It counts from a wall-clock start time rather than from ticks, so the time it
/// shows is the time that actually passed, whether the screen was open or not.
class SessionTimer extends ChangeNotifier {
  SessionTimer({this.kind = ''});

  /// Which timer this is (study, lecture, gym). Used as the storage key.
  final String kind;

  DateTime? _startedAt;
  Duration _accumulated = Duration.zero;
  Timer? _ticker;
  bool _running = false;

  /// Called whenever the clock changes state, so the screen can persist it.
  Future<void> Function(TimerSnapshot snapshot)? onPersist;
  int? refId;
  Map<String, Object?> extra = {};

  TimerSnapshot snapshot() => TimerSnapshot(
        running: _running,
        accumulatedMs: elapsed.inMilliseconds,
        startedAtMs: _running ? _startedAt?.millisecondsSinceEpoch : null,
        refId: refId,
        extra: extra,
      );

  /// Puts a clock back exactly where it was, including time spent with the app
  /// closed: the start time is kept, so the elapsed time keeps growing.
  void restore(TimerSnapshot s) {
    _ticker?.cancel();
    refId = s.refId;
    extra = Map<String, Object?>.from(s.extra);
    if (s.running && s.startedAtMs != null) {
      final start = DateTime.fromMillisecondsSinceEpoch(s.startedAtMs!);
      final sinceStart = DateTime.now().difference(start);
      // Anything accumulated before this run was already inside the start time.
      _accumulated = Duration.zero;
      _startedAt = start.isAfter(DateTime.now()) ? DateTime.now() : start;
      _running = true;
      if (sinceStart.isNegative) _startedAt = DateTime.now();
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
    } else {
      _accumulated = Duration(milliseconds: s.accumulatedMs);
      _startedAt = null;
      _running = false;
    }
    notifyListeners();
  }

  void _persist() {
    final cb = onPersist;
    if (cb == null) return;
    // Fire and forget: the clock must never wait on storage to move.
    cb(snapshot());
  }

  bool get running => _running;
  Duration get elapsed =>
      _accumulated + (_running && _startedAt != null ? DateTime.now().difference(_startedAt!) : Duration.zero);
  int get minutes => elapsed.inMinutes;

  void start() {
    if (_running) return;
    _startedAt = DateTime.now();
    _running = true;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
    _persist();
    notifyListeners();
  }

  void pause() {
    if (!_running) return;
    _accumulated = elapsed;
    _startedAt = null;
    _running = false;
    _ticker?.cancel();
    _persist();
    notifyListeners();
  }

  void reset() {
    _accumulated = Duration.zero;
    _startedAt = null;
    _running = false;
    _ticker?.cancel();
    refId = null;
    extra = {};
    _persist();
    notifyListeners();
  }

  void setMinutes(int minutes) {
    _accumulated = Duration(minutes: minutes);
    _startedAt = _running ? DateTime.now() : null;
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

/// Counts down from a set duration. Separate from [SessionTimer] (which counts
/// up for a lecture or a study block) because a focus session has to know when
/// it is over, and it can be paused and resumed without losing the remainder.
class FocusCountdown extends ChangeNotifier {
  FocusCountdown({Duration total = const Duration(minutes: 25)})
      : _total = total,
        _remaining = total;

  Duration _total;
  Duration _remaining;
  DateTime? _endsAt;
  DateTime? _pausedAt;
  Timer? _ticker;
  bool _running = false;
  bool _finished = false;
  VoidCallback? onFinished;

  Duration get total => _total;
  Duration get remaining => _remaining;
  bool get running => _running;
  bool get finished => _finished;
  double get progress =>
      _total.inSeconds == 0 ? 0 : (1 - _remaining.inSeconds / _total.inSeconds).clamp(0.0, 1.0);

  String get label {
    final m = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final sec = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${_remaining.inHours > 0 ? '${_remaining.inHours}:' : ''}$m:$sec';
  }

  void setTotal(Duration total) {
    _total = total;
    _remaining = total;
    _finished = false;
    _running = false;
    _endsAt = null;
    _ticker?.cancel();
    notifyListeners();
  }

  void start() {
    if (_running || _remaining.inMilliseconds <= 0) return;
    _endsAt = DateTime.now().add(_remaining);
    _running = true;
    _finished = false;
    _tick();
    notifyListeners();
  }

  void pause() {
    if (!_running) return;
    _remaining = _endsAt!.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
    _running = false;
    _pausedAt = DateTime.now();
    _ticker?.cancel();
    notifyListeners();
  }

  void resume() => start();

  /// Adopts a remainder measured outside this widget, such as the foreground
  /// service's end time, so the screen agrees with the notification.
  void syncTo(Duration remaining, {required bool running}) {
    _remaining = remaining.isNegative ? Duration.zero : remaining;
    _finished = false;
    _running = false;
    _ticker?.cancel();
    if (running && _remaining > Duration.zero) {
      start();
    } else {
      notifyListeners();
    }
  }

  void cancel() {
    _ticker?.cancel();
    _running = false;
    _finished = false;
    _remaining = _total;
    _endsAt = null;
    notifyListeners();
  }

  void _tick() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!_running || _endsAt == null) return;
      final left = _endsAt!.difference(DateTime.now());
      if (left.inMilliseconds <= 0) {
        _remaining = Duration.zero;
        _running = false;
        _finished = true;
        _ticker?.cancel();
        notifyListeners();
        onFinished?.call();
        return;
      }
      _remaining = left;
      notifyListeners();
    });
  }

  /// Minutes actually spent, rounded down, never zero once it has run.
  int get spentMinutes {
    final spent = _total.inMinutes - _remaining.inMinutes;
    if (_finished) return _total.inMinutes;
    return spent < 0 ? 0 : spent;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

class TimerDisplay extends StatelessWidget {
  const TimerDisplay({super.key, required this.timer, this.size = 42, this.color});

  final SessionTimer timer;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AnimatedBuilder(
      animation: timer,
      builder: (context, _) {
        final e = timer.elapsed;
        final h = e.inHours;
        final m = e.inMinutes.remainder(60).toString().padLeft(2, '0');
        final s = e.inSeconds.remainder(60).toString().padLeft(2, '0');
        return Text(
          h > 0 ? '$h:$m:$s' : '$m:$s',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
            color: color ?? c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}
