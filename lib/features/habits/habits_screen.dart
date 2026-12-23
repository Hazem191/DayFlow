import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';
import 'habit_editor_screen.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final s = ref.watch(stringsProvider);
    final c = context.c;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.habitTracker),
        actions: [
          IconButton(
            tooltip: s.addHabit,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _openEditor(context),
          ),
        ],
      ),
      body: store.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${s.error}\n$e')),
        data: (state) {
          final active = state.habits.where((h) => h.enabled && !h.paused).toList();
          final doneToday = active.where((h) => state.habitRatio(h) >= 1).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
            children: [
              SurfaceCard(
                child: Row(
                  children: [
                    ProgressRing(
                      progress: active.isEmpty ? 0 : doneToday / active.length,
                      size: 72,
                      stroke: 8,
                      child: Text(
                        '$doneToday/${active.length}',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.todayProgress, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            s.isArabic
                                ? 'أكملت $doneToday من ${active.length} عادات اليوم'
                                : 'You completed $doneToday of ${active.length} habits today',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              for (final habit in state.habits) ...[
                _HabitCard(state: state, habit: habit),
                const SizedBox(height: 12),
              ],
              if (state.habits.isEmpty)
                EmptyState(icon: Icons.track_changes_rounded, title: s.noData),
              const SizedBox(height: 8),
              Text(
                s.isArabic
                    ? 'العادات تقيس الاتجاه، لا الكمال. الأيام الجزئية تُحسب.'
                    : 'Habits measure direction, not perfection. Partial days still count.',
                style: TextStyle(fontSize: 11.5, color: c.textMuted, height: 1.4),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  const _HabitCard({required this.state, required this.habit});

  final AppState state;
  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final accent = Color(habit.color);
    final value = state.habitToday(habit.id);
    final ratio = state.habitRatio(habit);
    final streak = state.habitStreak(habit);
    final applies = habit.appliesOn(DateTime.now());
    final step = _step(habit);

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      onTap: () => _openDetail(context, ref),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(13)),
                child: Icon(appIcon(habit.icon), size: 19, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name(state.isArabic),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: habit.enabled ? c.textPrimary : c.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          '${_fmt(value)} / ${_fmt(habit.effectiveTarget)} ${habit.unit(state.isArabic)}',
                          style: TextStyle(fontSize: 12, color: c.textMuted),
                        ),
                        if (!applies) ...[
                          const SizedBox(width: 8),
                          CategoryPill(label: s.restDay, color: c.textMuted, dense: true),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              ProgressRing(
                progress: ratio,
                size: 44,
                stroke: 5,
                color: accent,
                child: Text(
                  '${(ratio * 100).round()}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (streak > 0)
                CategoryPill(
                  label: s.dayCount(streak),
                  color: c.warning,
                  icon: Icons.local_fire_department_rounded,
                  dense: true,
                ),
              const Spacer(),
              _StepButton(
                icon: Icons.remove_rounded,
                onTap: () => ref.read(appStoreProvider.notifier).addHabitValue(habit, -step),
              ),
              const SizedBox(width: 8),
              _StepButton(
                icon: Icons.add_rounded,
                accent: accent,
                onTap: () => ref.read(appStoreProvider.notifier).addHabitValue(habit, step),
              ),
              const SizedBox(width: 8),
              _StepButton(
                icon: Icons.check_rounded,
                accent: c.success,
                onTap: () => ref
                    .read(appStoreProvider.notifier)
                    .setHabitValue(habit, habit.effectiveTarget),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _step(Habit h) {
    switch (h.unitEn) {
      case 'min':
        return 15;
      case 'Juz':
        return 0.25;
      case 'pages':
        return 5;
      default:
        return 1;
    }
  }

  void _openDetail(BuildContext context, WidgetRef ref) {
    final s = ref.read(stringsProvider);
    final c = context.c;
    final state = ref.read(appStoreProvider).valueOrNull;
    if (state == null) return;
    showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(appIcon(habit.icon), color: Color(habit.color)),
              const SizedBox(width: 10),
              Expanded(child: Text(habit.name(s.isArabic), style: Theme.of(context).textTheme.headlineSmall)),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              StatTile(
                label: s.week,
                value: '${state.habitDaysMet(habit, 7)}/${state.habitDaysScheduled(habit, 7)}',
                icon: Icons.calendar_view_week_rounded,
                accent: Color(habit.color),
              ),
              const SizedBox(width: 10),
              StatTile(
                label: s.month,
                value: '${state.habitDaysMet(habit, 30)}/${state.habitDaysScheduled(habit, 30)}',
                icon: Icons.calendar_month_rounded,
                accent: Color(habit.color),
              ),
              const SizedBox(width: 10),
              StatTile(
                label: s.streak,
                value: '${state.habitStreak(habit)}',
                icon: Icons.local_fire_department_rounded,
                accent: c.warning,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(s.habitHistory, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Heatmap(
            days: state.lastNDays(35),
            color: Color(habit.color),
            values: {
              for (var i = 0; i < 35; i++)
                dateKey(DateTime.now().subtract(Duration(days: i))): (state.habitValue(
                          habit.id,
                          dateKey(DateTime.now().subtract(Duration(days: i))),
                        ) /
                        (habit.effectiveTarget <= 0 ? 1 : habit.effectiveTarget))
                    .clamp(0.0, 1.0),
            },
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final controller = TextEditingController(text: _fmt(habit.effectiveTarget));
                    final value = await showDialog<double>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(s.adjustGoal),
                        content: TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: s.target),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, double.tryParse(controller.text.trim())),
                            child: Text(s.save),
                          ),
                        ],
                      ),
                    );
                    if (value != null && value > 0) {
                      await ref.read(appStoreProvider.notifier).setHabitTargetOverride(habit, value);
                    }
                  },
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: Text(s.adjustGoal, style: const TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(appStoreProvider.notifier).updateHabit(habit.copyWith(paused: !habit.paused));
                    if (context.mounted) Navigator.pop(context);
                  },
                  icon: Icon(habit.paused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 17),
                  label: Text(habit.paused ? s.resumeHabit : s.pauseHabit, style: const TextStyle(fontSize: 12.5)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _openEditor(context, habit);
            },
            icon: const Icon(Icons.edit_rounded, size: 17),
            label: Text(s.editHabit, style: const TextStyle(fontSize: 12.5)),
          ),
          const SizedBox(height: 10),
          Text(
            s.isArabic
                ? 'الهدف المؤقت ينطبق على اليوم فقط ولا يغيّر سجلك السابق.'
                : 'A temporary target applies to today only and never rewrites your history.',
            style: TextStyle(fontSize: 11.5, color: c.textMuted, height: 1.4),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap, this.accent});

  final IconData icon;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = accent ?? c.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 38,
        height: 34,
        decoration: BoxDecoration(
          color: accent == null ? c.surfaceAlt : color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

/// Opens the editor for a new habit, or for an existing one.
void _openEditor(BuildContext context, [Habit? habit]) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => HabitEditorScreen(habit: habit)),
  );
}
