import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/state/app_store.dart';
import '../../core/services/session_timers.dart';
import '../../core/widgets/session_timer.dart';
import '../../core/widgets/widgets.dart';

class LectureScreen extends ConsumerStatefulWidget {
  const LectureScreen({super.key});

  @override
  ConsumerState<LectureScreen> createState() => _LectureScreenState();
}

class _LectureScreenState extends ConsumerState<LectureScreen> {
  final _timer = SessionTimer(kind: 'lecture');
  final _title = TextEditingController();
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
      _timer.onPersist = (snap) => saveSessionTimer(ref.read(repositoryProvider), 'lecture', snap);
      final snap = await loadSessionTimer(repo, 'lecture');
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
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final today = state.lectureMinutesToday;
    final target = 90;
    final sessions = state.lectureSessions.where((l) => l.date == state.todayKey).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.lectures)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.headphones_rounded, color: const Color(0xFF56A8F5), size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.lectureTarget, style: Theme.of(context).textTheme.titleMedium)),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: Column(
                    children: [
                      TimerDisplay(timer: _timer, size: 46),
                      const SizedBox(height: 4),
                      Text(
                        '${today} / $target ${s.minutes}',
                        style: TextStyle(fontSize: 12, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: LinearProgressIndicator(
                    value: (today / target).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: c.surfaceAlt,
                    color: const Color(0xFF56A8F5),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(hintText: s.lectureTitle),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          if (!_timer.running) {
                            if (_sessionId == null) {
                              final id = await ref.read(appStoreProvider.notifier).startLecture(_title.text.trim());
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
                                  await ref.read(appStoreProvider.notifier).finishLecture(id, minutes);
                                } else {
                                  await ref.read(appStoreProvider.notifier).addLectureMinutes(_title.text.trim(), minutes);
                                }
                                _timer.reset();
                                _title.clear();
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
              Expanded(child: StatTile(label: s.weeklyTotal, value: '${state.lectureMinutesWeek}', unit: s.minutes, icon: Icons.insights_rounded, accent: const Color(0xFF56A8F5))),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.today, value: '$today', unit: s.minutes, icon: Icons.today_rounded, accent: c.success)),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeader(title: s.sessionHistory),
          if (sessions.isEmpty)
            EmptyState(icon: Icons.headphones_rounded, title: s.noSessions)
          else
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < sessions.length; i++) ...[
                    if (i > 0) Divider(color: c.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        sessions[i].title.isEmpty ? s.listening : sessions[i].title,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(minutesLabel(sessions[i].minutes, arabic: s.isArabic), style: const TextStyle(fontSize: 11.5)),
                      trailing: IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                        onPressed: () => ref.read(appStoreProvider.notifier).deleteLecture(sessions[i].id),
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
