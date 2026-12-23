import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../app/l10n/strings.dart';
import '../../core/state/app_store.dart';
import '../../core/services/session_timers.dart';
import '../../core/widgets/session_timer.dart';
import '../../core/widgets/widgets.dart';

class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  final _timer = SessionTimer(kind: 'study');
  int? _subjectId;
  int? _topicId;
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
      _timer.onPersist = (snap) => saveSessionTimer(ref.read(repositoryProvider), 'study', snap);
      final snap = await loadSessionTimer(repo, 'study');
      if (snap == null || !mounted) return;
      setState(() {
        _sessionId = snap.refId;
        _subjectId = snap.extra['subjectId'] as int? ?? _subjectId;
        _topicId = snap.extra['topicId'] as int? ?? _topicId;
        _timer.restore(snap);
      });
    } catch (_) {
      // No database yet (a widget test, or the very first frame).
    }
  }


  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    _subjectId ??= state.subjects.isEmpty ? null : state.subjects.first.id;
    final topics = _subjectId == null ? <Topic>[] : state.topicsOf(_subjectId!);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.study),
        actions: [
          IconButton(
            tooltip: s.addSubject,
            onPressed: () => _addSubject(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          Row(
            children: [
              Expanded(child: StatTile(label: s.today, value: '${state.studyMinutesToday}', unit: '/ ${state.studyTargetMin} ${s.minutes}', icon: Icons.today_rounded, accent: c.primary)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.totalHours, value: (state.studyMinutesTotal / 60).toStringAsFixed(1), unit: s.hours, icon: Icons.schedule_rounded, accent: c.success)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: StatTile(label: s.mastered, value: '${state.masteredTopics}/${state.topics.length}', icon: Icons.verified_outlined, accent: c.success)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.needsRevision, value: '${state.revisionTopics}', icon: Icons.replay_rounded, accent: c.warning)),
            ],
          ),
          const SizedBox(height: 18),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 19, color: c.primary),
                    const SizedBox(width: 9),
                    Text(s.startSession, style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    CategoryPill(
                      label: '${state.planDay}/30',
                      color: c.primary,
                      icon: Icons.flag_outlined,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(s.subjects, style: TextStyle(fontSize: 12, color: c.textMuted)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: state.subjects.map((sub) {
                    final selected = sub.id == _subjectId;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _subjectId = sub.id;
                        _topicId = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? Color(sub.color).withValues(alpha: 0.18) : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: selected ? Color(sub.color) : Colors.transparent),
                        ),
                        child: Text(
                          sub.name,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Color(sub.color) : c.textPrimary),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                if (topics.isNotEmpty) ...[
                  Text(s.selectTopic, style: TextStyle(fontSize: 12, color: c.textMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: topics.map((t) {
                      final selected = t.id == _topicId;
                      return GestureDetector(
                        onTap: () => setState(() => _topicId = selected ? null : t.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected ? c.primarySoft : c.surfaceAlt,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            t.title,
                            style: TextStyle(fontSize: 11.5, color: selected ? c.primary : c.textMuted, fontWeight: FontWeight.w500),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 18),
                Center(child: TimerDisplay(timer: _timer, size: 40)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          if (_timer.running) {
                            _timer.pause();
                          } else {
                            if (_sessionId == null) {
                              final id = await ref.read(appStoreProvider.notifier).addStudySession(StudySession(
                                    id: 0,
                                    subjectId: _subjectId,
                                    topicId: _topicId,
                                    date: dateKey(DateTime.now()),
                                    startedAt: DateTime.now().toIso8601String(),
                                  ));
                              setState(() => _sessionId = id);
                            }
                            _timer.refId = _sessionId;
                            _timer.extra = {'subjectId': _subjectId, 'topicId': _topicId};
                            _timer.start();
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
                        onPressed: _timer.elapsed.inMinutes < 1 ? null : () => _finish(context, ref),
                        icon: const Icon(Icons.stop_rounded, size: 18),
                        label: Text(s.finish),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: s.subjects),
          if (state.subjects.isEmpty)
            EmptyState(icon: Icons.menu_book_rounded, title: s.noData)
          else
            ...state.subjects.map((sub) {
              final subTopics = state.topicsOf(sub.id);
              final mastered = subTopics.where((t) => t.level >= 5).length;
              final ratio = subTopics.isEmpty ? 0.0 : subTopics.where((t) => t.level >= 3).length / subTopics.length;
              final minutes = state.studySessions
                  .where((x) => x.subjectId == sub.id)
                  .fold<int>(0, (a, b) => a + b.minutes);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  onTap: () => context.push('/study/${sub.id}'),
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: Color(sub.color).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.menu_book_rounded, size: 18, color: Color(sub.color)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sub.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(
                              '$mastered/${subTopics.length} ${s.mastered} · ${(minutes / 60).toStringAsFixed(1)} ${s.hours}',
                              style: TextStyle(fontSize: 11, color: c.textMuted),
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 4,
                                backgroundColor: c.surfaceAlt,
                                color: Color(sub.color),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final minutes = _timer.elapsed.inMinutes;
    final objectives = TextEditingController();
    final understood = TextEditingController();
    final weak = TextEditingController();
    final next = TextEditingController();
    final saved = await showAppSheet<bool>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.endSession, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(minutesLabel(minutes, arabic: s.isArabic), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          LabeledField(label: s.learningObjectives, child: TextField(controller: objectives, maxLines: 2)),
          LabeledField(label: s.conceptsUnderstood, child: TextField(controller: understood, maxLines: 2)),
          LabeledField(label: s.weakPoints, child: TextField(controller: weak, maxLines: 2)),
          LabeledField(label: s.nextAction, child: TextField(controller: next, maxLines: 2)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (saved == true) {
      final id = _sessionId;
      if (id != null) {
        await ref.read(appStoreProvider.notifier).finishStudySession(
              id,
              minutes: minutes,
              objectives: objectives.text.trim(),
              understood: understood.text.trim(),
              weakPoints: weak.text.trim(),
              nextAction: next.text.trim(),
            );
      }
      if (_topicId != null) {
        final topic = ref.read(appStoreProvider).valueOrNull?.topics.where((t) => t.id == _topicId).firstOrNull;
        if (topic != null) {
          await ref.read(appStoreProvider.notifier).setTopicLevel(topic, topic.level == 0 ? 1 : topic.level);
        }
      }
      _timer.reset();
      setState(() => _sessionId = null);
    }
  }

  Future<void> _addSubject(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final controller = TextEditingController();
    await showAppSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.addSubject, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          TextField(controller: controller, textCapitalization: TextCapitalization.words, decoration: InputDecoration(hintText: s.subjectName)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await ref.read(appStoreProvider.notifier).saveSubject(Subject(id: 0, name: controller.text.trim(), color: 0xFF8B7CF6));
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}
