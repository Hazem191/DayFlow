import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class MyDayScreen extends ConsumerWidget {
  const MyDayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final s = ref.watch(stringsProvider);
    final c = context.c;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.myDay),
            Text(
              DateFormat.yMMMMEEEEd(s.isArabic ? 'ar' : 'en').format(DateTime.now()),
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400, color: c.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.recoverSchedule,
            onPressed: () => _recover(context, ref),
            icon: const Icon(Icons.auto_fix_high_rounded, size: 21),
          ),
          IconButton(
            tooltip: s.addActivity,
            onPressed: () => context.push('/activity/new'),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: store.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${s.error}\n$e')),
        data: (state) {
          final list = state.todayActivities;
          if (list.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: EmptyState(
                icon: Icons.event_note_rounded,
                title: s.noActivities,
                subtitle: s.planYourDay,
                action: FilledButton(onPressed: () => context.push('/activity/new'), child: Text(s.addActivity)),
              ),
            );
          }
          final conflicts = state.conflicts;
          return Column(
            children: [
              if (conflicts.isNotEmpty) _ConflictBanner(state: state),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 10, AppSpacing.screen, 120),
                  itemCount: list.length,
                  onReorder: (oldIndex, newIndex) {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final ordered = list.map((a) => a).toList();
                    final moved = ordered.removeAt(oldIndex);
                    ordered.insert(newIndex, moved);
                    // Reordering re-packs the day: times follow the new order.
                    var cursor = list.map((a) => a.startMin).reduce((a, b) => a < b ? a : b);
                    final updated = <Activity>[];
                    for (final a in ordered) {
                      if (a.startMin != cursor) updated.add(a.copyWith(startMin: cursor));
                      cursor += a.durationMin;
                    }
                    ref.read(appStoreProvider.notifier).reorderActivities(ordered.map((a) => a.id).toList());
                    if (updated.isNotEmpty) {
                      ref.read(appStoreProvider.notifier).shiftActivities(updated);
                    }
                  },
                  proxyDecorator: (child, index, animation) => Material(
                    color: Colors.transparent,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 1, end: 1.02).animate(animation),
                      child: child,
                    ),
                  ),
                  itemBuilder: (context, i) {
                    final a = list[i];
                    final isFirst = i == 0;
                    final isLast = i == list.length - 1;
                    return Padding(
                      key: ValueKey(a.id),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _TimelineBlock(
                        state: state,
                        activity: a,
                        index: i,
                        isFirst: isFirst,
                        isLast: isLast,
                        onTap: () => context.push('/activity/${a.id}'),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/activity/new'),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addActivity),
      ),
    );
  }

  Future<void> _recover(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final state = ref.read(appStoreProvider).valueOrNull;
    if (state == null) return;
    final shifted = _recoveryPlan(state);
    if (shifted.isEmpty) {
      showSnack(context, s.noChange);
      return;
    }
    final apply = await showAppSheet<bool>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.recoverSchedule, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(s.recoverBody, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          ...shifted.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 74,
                      child: Text(
                        timeLabel(a.startMin, arabic: s.isArabic),
                        style: TextStyle(fontSize: 12, color: context.c.textMuted),
                      ),
                    ),
                    Expanded(child: Text(a.title, style: const TextStyle(fontSize: 13.5))),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: context.c.textMuted),
                    const SizedBox(width: 8),
                    Text(
                      timeLabel(state.activities.firstWhere((x) => x.id == a.id).startMin, arabic: s.isArabic),
                      style: TextStyle(fontSize: 12, color: context.c.textMuted),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.apply),
          ),
        ],
      ),
    );
    if (apply == true) {
      await ref.read(appStoreProvider.notifier).shiftActivities(shifted);
      if (context.mounted) showSnack(context, s.recoverSchedule);
    }
  }

  /// Deterministic recovery: pending flexible activities are packed forward from now,
  /// fixed activities keep their time and act as anchors. Nothing is deleted.
  List<Activity> _recoveryPlan(AppState state) {
    final now = nowMinutes();
    var cursor = now + (5 - now % 5) % 5;
    final pending = state.todayActivities
        .where((a) {
          final st = state.statusOf(a.id);
          return st != ActivityStatus.completed && st != ActivityStatus.skipped;
        })
        .toList();
    final updated = <Activity>[];
    for (final a in pending) {
      if (a.isFixed) {
        if (a.startMin > cursor) cursor = a.startMin;
        cursor = (a.endMin > cursor ? a.endMin : cursor);
        continue;
      }
      final newStart = cursor;
      if (newStart != a.startMin) {
        updated.add(a.copyWith(startMin: newStart));
      }
      cursor += a.durationMin;
    }
    return updated;
  }
}

class _ConflictBanner extends StatelessWidget {
  const _ConflictBanner({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final conflicts = state.conflicts;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 19, color: c.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${conflicts.first[0].title} ↔ ${conflicts.first[1].title}',
              style: TextStyle(fontSize: 12.5, color: c.textPrimary),
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineBlock extends ConsumerWidget {
  const _TimelineBlock({
    required this.state,
    required this.activity,
    required this.index,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final AppState state;
  final Activity activity;
  final int index;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final s = ref.watch(stringsProvider);
    final status = state.statusOf(activity.id);
    final category = state.categoryOf(activity.category);
    final accent = Color(category?.color ?? 0xFF8B7CF6);
    final done = status == ActivityStatus.completed;
    final skipped = status == ActivityStatus.skipped;
    final running = status == ActivityStatus.inProgress;

    return IntrinsicHeight(
      child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 58,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  timeLabel(activity.startMin, arabic: s.isArabic),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Timeline rail
        SizedBox(
          width: 18,
          child: Column(
            children: [
              Container(
                width: 2,
                height: 14,
                color: isFirst ? Colors.transparent : c.border,
              ),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: done ? accent : (running ? accent : c.surface),
                  border: Border.all(color: accent.withValues(alpha: done ? 1 : 0.55), width: 2),
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: isLast ? Colors.transparent : c.border,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4, top: 4),
            child: SurfaceCard(
              onTap: onTap,
              padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                activity.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: done || skipped ? c.textMuted : c.textPrimary,
                                  decoration: skipped ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                            if (running)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(start: 6),
                                child: Icon(Icons.play_circle_fill_rounded, size: 15, color: accent),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        CategoryPill(
                          label: category?.label(s.isArabic) ?? activity.category,
                          color: accent,
                          dense: true,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${timeLabel(activity.startMin, arabic: s.isArabic)} – ${timeLabel(activity.endMin, arabic: s.isArabic)}'
                          ' · ${minutesLabel(activity.durationMin, arabic: s.isArabic)}',
                          style: TextStyle(fontSize: 10.5, color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Icon(Icons.drag_indicator_rounded, size: 17, color: c.border),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, size: 18, color: c.textMuted),
                    onSelected: (value) async {
                      final store = ref.read(appStoreProvider.notifier);
                      switch (value) {
                        case 'complete':
                          await store.setActivityStatus(activity, ActivityStatus.completed);
                        case 'skip':
                          await store.setActivityStatus(activity, ActivityStatus.skipped);
                        case 'reset':
                          await store.setActivityStatus(activity, ActivityStatus.notStarted);
                        case 'edit':
                          if (context.mounted) context.push('/activity/${activity.id}');
                        case 'delete':
                          final ok = await confirmDialog(
                            context,
                            title: s.deleteActivity,
                            message: s.confirmDelete,
                            confirmLabel: s.delete,
                          );
                          if (ok) await store.deleteActivity(activity.id);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'complete', child: Text(s.complete)),
                      PopupMenuItem(value: 'skip', child: Text(s.skip)),
                      PopupMenuItem(value: 'reset', child: Text(s.notStarted)),
                      PopupMenuItem(value: 'edit', child: Text(s.editActivity)),
                      PopupMenuItem(value: 'delete', child: Text(s.delete, style: TextStyle(color: c.danger))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      ),
    );
  }
}
