import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class SubjectDetailScreen extends ConsumerWidget {
  const SubjectDetailScreen({super.key, required this.subjectId});

  final int subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final subject = state.subjects.where((x) => x.id == subjectId).firstOrNull;
    if (subject == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(s.noData)));
    }
    final topics = state.topicsOf(subjectId);
    final sessions = state.studySessions.where((x) => x.subjectId == subjectId).toList();
    final accent = Color(subject.color);
    final levelLabels = [
      s.lvlNotStarted,
      s.lvlStudied,
      s.lvlUnderstood,
      s.lvlExplain,
      s.lvlPracticed,
      s.lvlMastered,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(subject.name),
        actions: [
          IconButton(
            onPressed: () => _addTopic(context, ref, subject),
            icon: const Icon(Icons.add_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'delete') {
                final ok = await confirmDialog(context, title: s.delete, message: s.confirmDelete, confirmLabel: s.delete);
                if (ok) {
                  await ref.read(appStoreProvider.notifier).deleteSubject(subject.id);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (context) => [PopupMenuItem(value: 'delete', child: Text(s.delete, style: TextStyle(color: c.danger)))],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          Row(
            children: [
              Expanded(child: StatTile(label: s.topics, value: '${topics.length}', icon: Icons.list_alt_rounded, accent: accent)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.mastered, value: '${topics.where((t) => t.level >= 5).length}', icon: Icons.verified_outlined, accent: c.success)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.hours, value: (sessions.fold<int>(0, (a, b) => a + b.minutes) / 60).toStringAsFixed(1), icon: Icons.schedule_rounded, accent: c.warning)),
            ],
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: s.topics,
            action: TextButton(onPressed: () => _addTopic(context, ref, subject), child: Text(s.addTopic)),
          ),
          if (topics.isEmpty)
            EmptyState(icon: Icons.list_alt_rounded, title: s.noData)
          else
            ...topics.map((topic) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(topic.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          ),
                          if (topic.needsRevision)
                            CategoryPill(label: s.needsRevision, color: c.warning, dense: true),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: List.generate(6, (i) {
                          final filled = topic.level > 0 && i < topic.level;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => ref.read(appStoreProvider.notifier).setTopicLevel(topic, i + 1),
                              child: Container(
                                height: 26,
                                margin: EdgeInsetsDirectional.only(end: i == 5 ? 0 : 4),
                                decoration: BoxDecoration(
                                  color: filled ? accent.withValues(alpha: 0.85) : c.surfaceAlt,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Center(
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: filled ? Colors.white : c.textMuted),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              levelLabels[topic.level.clamp(0, 5)],
                              style: TextStyle(fontSize: 11.5, color: accent, fontWeight: FontWeight.w600),
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: Icon(Icons.more_horiz_rounded, size: 18, color: c.textMuted),
                            onSelected: (v) async {
                              final store = ref.read(appStoreProvider.notifier);
                              if (v == 'revision') {
                                await store.saveTopic(topic.copyWith(needsRevision: !topic.needsRevision));
                              } else if (v == 'delete') {
                                await store.deleteTopic(topic.id);
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(value: 'revision', child: Text(s.markRevision)),
                              PopupMenuItem(value: 'delete', child: Text(s.delete, style: TextStyle(color: c.danger))),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          SectionHeader(title: s.sessionHistory),
          if (sessions.isEmpty)
            EmptyState(icon: Icons.timer_outlined, title: s.noSessions)
          else
            ...sessions.take(10).map((session) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(session.date, style: TextStyle(fontSize: 12, color: c.textMuted)),
                          const Spacer(),
                          Text(minutesLabel(session.minutes, arabic: s.isArabic), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      if (session.objectives.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(session.objectives, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                      ],
                      if (session.nextAction.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('${s.nextAction}: ${session.nextAction}', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _addTopic(BuildContext context, WidgetRef ref, Subject subject) async {
    final s = ref.read(stringsProvider);
    final controller = TextEditingController();
    await showAppSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.addTopic, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          TextField(controller: controller, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(hintText: s.topicTitle)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await ref.read(appStoreProvider.notifier).saveTopic(Topic(id: 0, subjectId: subject.id, title: controller.text.trim()));
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}
