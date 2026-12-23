import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/services/focus_alert.dart';
import '../../core/services/focus_records.dart';
import 'focus_restore.dart';
import '../../core/services/focus_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/session_timer.dart';
import '../../core/widgets/widgets.dart';

/// Countdown focus timer: pick something from today's plan, run a countdown,
/// log what was actually spent on it, and optionally take a short break.
class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> with WidgetsBindingObserver {
  final FocusCountdown _countdown = FocusCountdown();
  Activity? _activity;
  int _durationMin = 25;
  late final TextEditingController _minutesCtl =
      TextEditingController(text: '25');
  bool _breakAfter = true;
  bool _breakMode = false;
  DateTime? _startedAt;
  int _todayMinutes = 0;

  @override
  void initState() {
    super.initState();
    _countdown.onFinished = _onFinished;
    WidgetsBinding.instance.addObserver(this);
    // A session may already be running from before the app was closed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncWithService());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncWithService();
  }

  /// Brings the screen in line with the foreground service: paused or stopped
  /// from the notification, or still running after the app was closed.
  Future<void> _syncWithService() async {
    // Sessions that ended while the app was closed are recorded first, so the
    // day and the statistics are right before the screen is drawn.
    var written = 0;
    try {
      written = await drainPendingFocusRecords(ref.read(repositoryProvider));
    } catch (_) {
      // No database yet (a widget test, or the very first frame).
    }
    final service = await FocusService.current();
    if (!mounted) return;
    if (written > 0) {
      await ref.read(appStoreProvider.notifier).reload();
      await _refreshToday();
    }
    if (service == null) {
      if (_countdown.running || _countdown.total != _countdown.remaining) {
        _countdown.cancel();
        setState(() {});
      }
      return;
    }
    List<Activity> activities;
    try {
      activities = ref.read(appStoreProvider).valueOrNull?.activities ?? const [];
    } catch (_) {
      // No store yet (first frame, or a widget test without a database).
      activities = const [];
    }
    final restored = RestoredFocus.from(service, activities);
    if (restored == null) {
      if (_countdown.running || _countdown.total != _countdown.remaining) {
        _countdown.cancel();
        setState(() {});
      }
      return;
    }
    // A session restored from the service brings its task with it, otherwise
    // the screen shows the task picker and looks like nothing ever ran.
    _activity = restored.activity;
    _breakMode = restored.breakMode;
    _durationMin = restored.remaining.inMinutes > 0 ? restored.remaining.inMinutes : _durationMin;
    _countdown.syncTo(restored.remaining, running: restored.running);
    setState(() {});
  }

  @override
  void dispose() {
    _minutesCtl.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _countdown.dispose();
    super.dispose();
  }

  S get _s => ref.read(stringsProvider);

  /// The person can silence the end-of-session alert in Settings; on by default.
  bool get _soundOn {
    final settings = ref.read(appStoreProvider).valueOrNull?.settings ?? const {};
    return focusSoundEnabled(settings);
  }

  Future<void> _refreshToday() async {
    final activity = _activity;
    if (activity == null) return;
    try {
      final sessions = await ref.read(repositoryProvider).focusSessionsFor(dateKey(DateTime.now()));
      final minutes = sessions
          .where((x) => x.activityId == activity.id)
          .fold<int>(0, (sum, x) => sum + x.minutes);
      if (mounted) setState(() => _todayMinutes = minutes);
    } catch (_) {
      // A totals refresh must never break the timer itself.
    }
  }

  Future<void> _startSession() async {
    final s = _s;
    final activity = _activity;
    if (activity == null) return;
    _startedAt = DateTime.now();
    _breakMode = false;
    _countdown.setTotal(Duration(minutes: _durationMin));
    _countdown.start();
    setState(() {});
    await NotificationService.instance.scheduleFocusEnd(
      when: DateTime.now().add(Duration(minutes: _durationMin)),
      title: s.focusEnded,
      body: s.focusEndedBody(activity.title),
      sound: _soundOn,
    );
    // The foreground service is what keeps the countdown visible and accurate
    // once the app is in the background or closed.
    await FocusService.start(
      activityId: activity.id,
      title: activity.title,
      duration: Duration(minutes: _durationMin),
      silent: !_soundOn,
    );
  }

  Future<void> _pauseSession() async {
    _countdown.pause();
    await NotificationService.instance.cancelFocusEnd();
    await FocusService.pause();
    setState(() {});
  }

  Future<void> _resumeSession() async {
    final s = _s;
    final activity = _activity;
    _countdown.resume();
    setState(() {});
    await FocusService.resume(remainingMs: _countdown.remaining.inMilliseconds);
    if (activity != null) {
      await NotificationService.instance.scheduleFocusEnd(
        when: DateTime.now().add(_countdown.remaining),
        title: s.focusEnded,
        body: s.focusEndedBody(activity.title),
        sound: _soundOn,
      );
    }
  }

  /// Ends a running session before its time is up. The minutes actually spent
  /// are what gets recorded, and he is told the number so it is not a guess.
  Future<void> _endSessionEarly() async {
    final s = _s;
    final activity = _activity;
    final spent = _countdown.total - _countdown.remaining;
    await NotificationService.instance.cancelFocusEnd();
    await FocusService.stop();
    var written = 0;
    var minutes = 0;
    try {
      final pending = await FocusService.drainPending();
      minutes = pending.fold<int>(0, (sum, r) => sum + r.minutes);
      written = await drainPendingFocusRecords(ref.read(repositoryProvider), source: () async => pending);
      if (written > 0) await ref.read(appStoreProvider.notifier).reload();
    } catch (_) {
      // No database yet: the screen still ends the session cleanly.
    }
    _countdown.cancel();
    setState(() {});
    await _refreshToday();
    if (!mounted) return;
    if (written > 0 && minutes > 0) {
      showSnack(context, s.focusEndedEarlySaved(minutes));
    } else if (spent.inMinutes < 1 && activity != null) {
      showSnack(context, s.focusEndedEarlyNothing, error: true);
    }
  }

  Future<void> _cancelSession() async {
    await NotificationService.instance.cancelFocusEnd();
    await FocusService.stop();
    final activity = _activity;
    if (!_breakMode && activity != null) {
      // A cancelled session still counts the time actually spent: the service
      // queues it on stop, and draining writes it.
      await drainPendingFocusRecords(ref.read(repositoryProvider));
      await ref.read(appStoreProvider.notifier).reload();
    }
    _countdown.cancel();
    setState(() {});
    await _refreshToday();
  }

  Future<void> _onFinished() async {
    if (!mounted) return;
    final s = _s;
    // The alarm tone itself is played by the foreground service, which owns the
    // session and runs whether or not this screen is on top. Only the haptic
    // stays here, so the sound never plays twice.
    HapticFeedback.heavyImpact();

    if (_breakMode) {
      _breakMode = false;
      await FocusService.stop();
      _countdown.cancel();
      setState(() {});
      showSnack(context, s.focusEnded);
      return;
    }

    final activity = _activity;
    if (activity != null) {
      // The service queued this completion when the countdown hit zero; draining
      // writes it, so there is exactly one writer and one record.
      await drainPendingFocusRecords(ref.read(repositoryProvider));
      await ref.read(appStoreProvider.notifier).reload();
      await _refreshToday();
    }
    if (!mounted) return;
    final takeBreak = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.focusEnded),
        content: Text(activity == null ? '' : s.focusEndedBody(activity.title)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.focusNoBreak)),
          if (_breakAfter)
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.focusBreak)),
        ],
      ),
    );
    if (!mounted) return;
    if (takeBreak == true) {
      setState(() {
        _breakMode = true;
        _durationMin = 5;
      });
      _countdown.setTotal(const Duration(minutes: 5));
      _countdown.start();
      await FocusService.start(
        activityId: _activity?.id ?? 0,
        title: s.focusBreakRunning,
        duration: const Duration(minutes: 5),
        breakMode: true,
      );
      await NotificationService.instance.scheduleFocusEnd(
        when: DateTime.now().add(const Duration(minutes: 5)),
        title: s.focusBreakRunning,
        body: s.focusBreakRunning,
        sound: _soundOn,
      );
    } else {
      await FocusService.stop();
      _countdown.cancel();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final store = ref.watch(appStoreProvider);
    final c = context.c;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.focusTimer),
        actions: [
          IconButton(
            tooltip: s.focusStats,
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => context.push('/focus/stats'),
          ),
        ],
      ),
      body: store.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${s.error}\n$e')),
        data: (state) {
          final activity = _activity;
          if (activity == null) {
            final today = state.activities
                .where((a) => a.enabled && recurrenceMatches(a.recurrence, DateTime.now(), a.createdDate))
                .toList()
              ..sort((a, b) => a.startMin.compareTo(b.startMin));
            return ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 10, AppSpacing.screen, 40),
              children: [
                Text(s.focusPickTask, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                if (today.isEmpty)
                  EmptyState(icon: Icons.timer_outlined, title: s.focusNoActivities)
                else
                  for (final a in today) ...[
                    SurfaceCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      onTap: () {
                        setState(() => _activity = a);
                        _refreshToday();
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: c.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(appIcon(a.category == 'study' ? 'book' : 'target'),
                                size: 18, color: c.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(a.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                          ),
                          Text(timeLabel(a.startMin, arabic: s.isArabic),
                              style: TextStyle(fontSize: 12, color: c.textMuted)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            );
          }

          final running = _countdown.running;
          final started = _countdown.total != _countdown.remaining || running;
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 10, AppSpacing.screen, 40),
            children: [
              SurfaceCard(
                padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _breakMode ? s.focusBreakRunning : activity.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (!_breakMode)
                          TextButton(
                            onPressed: running ? null : () => setState(() => _activity = null),
                            child: Text(s.focusChangeTask, style: const TextStyle(fontSize: 11.5)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AnimatedBuilder(
                      animation: _countdown,
                      builder: (context, _) => ProgressRing(
                        progress: _countdown.progress,
                        size: 232,
                        stroke: 10,
                        color: _breakMode ? c.success : c.primary,
                        child: Text(
                          _countdown.label,
                          style: TextStyle(
                            fontSize: 62,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -2,
                            color: c.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (!_breakMode)
                      Text(
                        s.focusOnTask(_todayMinutes),
                        style: TextStyle(fontSize: 12, color: c.textMuted),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!started)
                          FilledButton.icon(
                            onPressed: _startSession,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(s.focusStart),
                          )
                        else ...[
                          FilledButton.icon(
                            onPressed: running ? _pauseSession : _resumeSession,
                            icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                            label: Text(running ? s.focusPause : s.focusResume),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: _endSessionEarly,
                            icon: const Icon(Icons.stop_rounded, size: 18),
                            label: Text(s.focusEndNow, style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (!_breakMode) ...[
                const SizedBox(height: 18),
                Text(s.focusDuration, style: TextStyle(fontSize: 12, color: c.textMuted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in [10, 15, 25, 30, 45, 60])
                      ChoiceChip(
                        label: Text('$m ${s.minutesUnit}', style: const TextStyle(fontSize: 12.5)),
                        selected: _durationMin == m,
                        onSelected: running
                            ? null
                            : (_) {
                                setState(() => _durationMin = m);
                                _minutesCtl.text = '$m';
                                _countdown.setTotal(Duration(minutes: m));
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                // Any number he types is the number that runs. The presets are
                // shortcuts, not the limit.
                Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: TextField(
                        controller: _minutesCtl,
                        enabled: !running,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: s.focusCustomMinutes,
                          labelStyle: const TextStyle(fontSize: 11.5),
                        ),
                        onChanged: (v) {
                          final m = int.tryParse(v.trim());
                          if (m == null || m < 1) return;
                          final capped = m > 600 ? 600 : m;
                          setState(() => _durationMin = capped);
                          _countdown.setTotal(Duration(minutes: capped));
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.focusMinutesHint(_durationMin),
                        style: TextStyle(fontSize: 11.5, color: c.textMuted, height: 1.4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _breakAfter,
                  onChanged: running ? null : (v) => setState(() => _breakAfter = v),
                  title: Text(s.focusAfterSession, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
