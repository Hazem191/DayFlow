import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/services/session_timers.dart';
import '../../core/widgets/session_timer.dart';
import '../../core/widgets/widgets.dart';

class GymScreen extends ConsumerStatefulWidget {
  const GymScreen({super.key});

  @override
  ConsumerState<GymScreen> createState() => _GymScreenState();
}

class _GymScreenState extends ConsumerState<GymScreen> {
  final _timer = SessionTimer(kind: 'gym');
  final _note = TextEditingController();
  String _type = 'Push';
  int? _sessionId;

  @override
  void initState() {
    super.initState();
    _wireTimer();
  }

  /// The clock and the row it belongs to are read back from disk, so leaving
  /// the screen or killing the app does not restart the session at zero.
  Future<void> _wireTimer() async {
    try {
      final repo = ref.read(repositoryProvider);
      _timer.onPersist = (snap) => saveSessionTimer(ref.read(repositoryProvider), 'gym', snap);
      final snap = await loadSessionTimer(repo, 'gym');
      if (snap == null || !mounted) return;
      setState(() {
        _sessionId = snap.refId;
        _timer.restore(snap);
      });
    } catch (_) {
      // No database yet (a widget test, or the very first frame).
    }
  }


  @override
  void dispose() {
    _timer.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    const accent = Color(0xFFF0B45C);
    final today = state.gymMinutesToday;
    final weekSessions = state.workoutSessions
        .where((w) => w.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 6)))) >= 0)
        .length;
    final scheduledThisWeek = state.gymDays.length;
    final recent = state.workoutSessions.take(6).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.gym)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          if (state.isRestDay)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bedtime_outlined, size: 17, color: c.textMuted),
                    const SizedBox(width: 10),
                    Text(s.restDayHint, style: TextStyle(fontSize: 12.5, color: c.textMuted)),
                  ],
                ),
              ),
            ),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.fitness_center_rounded, color: accent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.gymTarget, style: Theme.of(context).textTheme.titleMedium)),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['Push', 'Pull', 'Legs', 'Full body', 'Cardio'].map((t) {
                    final selected = t == _type;
                    return GestureDetector(
                      onTap: () => setState(() => _type = t),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? accent.withValues(alpha: 0.18) : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: selected ? accent : Colors.transparent),
                        ),
                        child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? accent : c.textPrimary)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Column(
                    children: [
                      TimerDisplay(timer: _timer, size: 46),
                      const SizedBox(height: 4),
                      Text('$today / 60 ${s.minutes}', style: TextStyle(fontSize: 12, color: c.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: LinearProgressIndicator(
                    value: (today / 60).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: c.surfaceAlt,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          if (!_timer.running) {
                            if (_sessionId == null) {
                              final id = await ref.read(appStoreProvider.notifier).startWorkout(_type);
                              setState(() => _sessionId = id);
                            }
                            _timer.refId = _sessionId;
                            _timer.extra = {};
                            _timer.start();
                          } else {
                            _timer.pause();
                          }
                          setState(() {});
                        },
                        icon: Icon(_timer.running ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18),
                        label: Text(_timer.running ? s.pause : (_timer.elapsed.inSeconds > 0 ? s.resume : s.start)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _timer.elapsed.inMinutes < 1
                            ? null
                            : () async {
                                final minutes = _timer.elapsed.inMinutes;
                                final id = _sessionId;
                                if (id != null) {
                                  await ref.read(appStoreProvider.notifier).finishWorkout(id, minutes, note: _note.text.trim());
                                }
                                _timer.reset();
                                _note.clear();
                                setState(() => _sessionId = null);
                                if (context.mounted) showSnack(context, minutesLabel(minutes, arabic: s.isArabic));
                              },
                        icon: const Icon(Icons.stop_rounded, size: 18),
                        label: Text(s.finish),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: StatTile(label: s.weeklyConsistency, value: '$weekSessions', unit: '/ $scheduledThisWeek', icon: Icons.calendar_view_week_rounded, accent: accent)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.today, value: '$today', unit: s.minutes, icon: Icons.today_rounded, accent: c.success)),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeader(title: s.sessionHistory),
          if (recent.isEmpty)
            EmptyState(icon: Icons.fitness_center_rounded, title: s.noSessions)
          else
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    if (i > 0) Divider(color: c.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(recent[i].type.isEmpty ? s.workout : recent[i].type, style: const TextStyle(fontSize: 14)),
                      subtitle: Text('${recent[i].date} · ${minutesLabel(recent[i].minutes, arabic: s.isArabic)}', style: const TextStyle(fontSize: 11.5)),
                      trailing: IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                        onPressed: () => ref.read(appStoreProvider.notifier).deleteWorkout(recent[i].id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
