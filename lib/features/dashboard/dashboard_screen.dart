import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';
import '../log_session/log_session_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final s = ref.watch(stringsProvider);

    return Scaffold(
      body: store.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${s.error}\n$e')),
        data: (state) => RefreshIndicator(
          onRefresh: () => ref.read(appStoreProvider.notifier).reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 28),
            children: [
              _Header(state: state),
              const SizedBox(height: 20),
              _WhatsNextCard(state: state),
              const SizedBox(height: 22),
              _QuickActions(state: state),
              const SizedBox(height: 22),
              SectionHeader(
                title: s.todaysOverview,
                action: TextButton(
                  onPressed: () => context.go('/day'),
                  child: Text(s.myDay),
                ),
              ),
              _Overview(state: state),
              const SizedBox(height: 20),
              _ReviewPrompt(state: state),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final now = DateTime.now();
    final dateText = DateFormat.yMMMMEEEEd(state.isArabic ? 'ar' : 'en').format(now);
    final motivation = s.motivation[now.day % s.motivation.length];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Always show the avatar: it is the person's own app, and with
                  // no name or photo it falls back to the generic person icon.
                  ProfileAvatar(profile: state.profile, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.greetingFor(now.hour, state.profileName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textMuted, letterSpacing: 0.2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                s.appName,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -1),
              ),
              const SizedBox(height: 6),
              Text(dateText, style: TextStyle(fontSize: 13, color: c.textMuted)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  motivation,
                  textDirection: Directionality.of(context),
                  style: TextStyle(fontSize: 12.5, height: 1.35, color: c.textPrimary.withValues(alpha: 0.9)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        ProgressRing(
          progress: state.completionRatio,
          size: 104,
          stroke: 10,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${state.completionPercent}%',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.8),
              ),
              Text(
                s.dailyProgress,
                style: TextStyle(fontSize: 9, color: c.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WhatsNextCard extends ConsumerWidget {
  const _WhatsNextCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final next = state.nextActivity;
    final store = ref.read(appStoreProvider.notifier);

    if (next == null) {
      return SurfaceCard(
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: c.success.withValues(alpha: 0.15), shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, color: c.success),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.allDone, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(s.nothingNext, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final category = state.categoryOf(next.category);
    final accent = Color(category?.color ?? 0xFF8B7CF6);
    final log = state.logOf(next.id);
    final running = log?.status == ActivityStatus.inProgress;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: c.isDark
              ? [accent.withValues(alpha: 0.22), c.surface]
              : [accent.withValues(alpha: 0.14), c.surface],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                s.whatsNext,
                textDirection: Directionality.of(context),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: s.isArabic ? 0 : 1.2,
                  color: accent,
                ),
              ),
              const Spacer(),
              if (running)
                _LiveTimer(startedAt: log?.startedAt, color: accent)
              else
                Text(
                  '${timeLabel(next.startMin, arabic: state.isArabic)} · ${minutesLabel(next.durationMin, arabic: state.isArabic)}',
                  style: TextStyle(fontSize: 12, color: c.textMuted),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            next.title,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4, height: 1.25),
          ),
          if (next.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(next.description, style: TextStyle(fontSize: 13, height: 1.4, color: c.textMuted)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              CategoryPill(
                label: category?.label(state.isArabic) ?? next.category,
                color: accent,
                icon: appIcon(category?.icon ?? 'spark'),
              ),
              const SizedBox(width: 8),
              CategoryPill(
                label: next.isFixed ? s.fixed : s.flexible,
                color: next.isFixed ? c.warning : c.textMuted,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => running
                      ? store.setActivityStatus(next, ActivityStatus.completed)
                      : store.setActivityStatus(next, ActivityStatus.inProgress),
                  child: Text(running ? s.complete : s.start),
                ),
              ),
              const SizedBox(width: 8),
              _IconAction(
                icon: Icons.check_rounded,
                tooltip: s.complete,
                onTap: () => store.setActivityStatus(next, ActivityStatus.completed),
              ),
              const SizedBox(width: 8),
              _IconAction(
                icon: Icons.redo_rounded,
                tooltip: s.skip,
                onTap: () => store.setActivityStatus(next, ActivityStatus.skipped),
              ),
              const SizedBox(width: 8),
              _IconAction(
                icon: Icons.schedule_rounded,
                tooltip: s.reschedule,
                onTap: () => _reschedule(context, ref, next),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _reschedule(BuildContext context, WidgetRef ref, Activity activity) async {
    final s = ref.read(stringsProvider);
    var minutes = activity.startMin;
    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (context, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.reschedule, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text(activity.title, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
            TimeField(
              minutes: minutes,
              arabic: s.isArabic,
              onChanged: (v) => setSheetState(() => minutes = v),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                await ref.read(appStoreProvider.notifier).saveActivity(activity.copyWith(startMin: minutes));
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 19, color: c.textMuted),
        ),
      ),
    );
  }
}

class _LiveTimer extends StatefulWidget {
  const _LiveTimer({required this.startedAt, required this.color});

  final String? startedAt;
  final Color color;

  @override
  State<_LiveTimer> createState() => _LiveTimerState();
}

class _LiveTimerState extends State<_LiveTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(widget.startedAt ?? '');
    final elapsed = start == null ? Duration.zero : DateTime.now().difference(start);
    final mm = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = elapsed.inHours;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            h > 0 ? '$h:$mm:$ss' : '$mm:$ss',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: widget.color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends ConsumerWidget {
  const _QuickActions({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    // Only offer what this person actually has in their day: nothing forced.
    final cats = state.activities.where((a) => a.enabled).map((a) => a.category).toSet();
    final actions = <_Quick>[
      _Quick(s.logSession, Icons.playlist_add_check_rounded, () => showLogSessionSheet(context, ref, state)),
      _Quick(s.addTask, Icons.add_task_rounded, () => _addTask(context, ref)),
      _Quick(s.focusTimer, Icons.hourglass_bottom_rounded, () => context.push('/focus')),
      if (cats.contains('study')) _Quick(s.startStudy, Icons.timer_outlined, () => context.push('/study')),
      if (cats.contains('quran')) _Quick(s.startQuran, Icons.mosque_rounded, () => context.push('/quran')),
      if (cats.contains('lecture')) _Quick(s.startLecture, Icons.headphones_rounded, () => context.push('/lectures')),
      if (cats.contains('gym')) _Quick(s.startGym, Icons.fitness_center_rounded, () => context.push('/gym')),
      if (cats.contains('reading')) _Quick(s.addReading, Icons.auto_stories_rounded, () => context.push('/reading')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: s.quickActions),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final a in actions)
              Builder(builder: (context) {
              final c = context.c;
              return InkWell(
                onTap: a.onTap,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 96,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(a.icon, size: 21, color: c.primary),
                      const SizedBox(height: 8),
                      Text(
                        a.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(fontSize: 11, height: 1.2, color: c.textPrimary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  Future<void> _addTask(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final controller = TextEditingController();
    await showAppSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.addTask, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: s.taskTitle),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              await ref.read(appStoreProvider.notifier).saveTask(Task(
                    id: 0,
                    title: text,
                    createdDate: dateKey(DateTime.now()),
                    dueDate: dateKey(DateTime.now()),
                  ));
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}

class _Quick {
  _Quick(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

class _Overview extends ConsumerWidget {
  const _Overview({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final s = ref.watch(stringsProvider);
    final list = state.todayActivities;
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.event_note_rounded,
        title: s.noActivities,
        subtitle: s.planYourDay,
        action: FilledButton(onPressed: () => context.push('/activity/new'), child: Text(s.addActivity)),
      );
    }
    final shown = list.take(7).toList();
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) Divider(color: c.border.withValues(alpha: 0.6), height: 1),
            _OverviewRow(state: state, activity: shown[i]),
          ],
        ],
      ),
    );
  }
}

class _OverviewRow extends ConsumerWidget {
  const _OverviewRow({required this.state, required this.activity});

  final AppState state;
  final Activity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final s = ref.watch(stringsProvider);
    final status = state.statusOf(activity.id);
    final category = state.categoryOf(activity.category);
    final accent = Color(category?.color ?? 0xFF8B7CF6);
    final done = status == ActivityStatus.completed;

    return InkWell(
      onTap: () => ref.read(appStoreProvider.notifier).setActivityStatus(
            activity,
            done ? ActivityStatus.notStarted : ActivityStatus.completed,
          ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            StatusDot(status: status),
            const SizedBox(width: 12),
            SizedBox(
              width: 62,
              child: Text(
                timeLabel(activity.startMin, arabic: state.isArabic),
                style: TextStyle(fontSize: 11.5, color: c.textMuted, fontWeight: FontWeight.w500),
              ),
            ),
            Expanded(
              child: Text(
                activity.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: done ? c.textMuted : c.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: c.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewPrompt extends ConsumerWidget {
  const _ReviewPrompt({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    if (state.reviewToday != null) return const SizedBox.shrink();
    if (DateTime.now().hour < 19) return const SizedBox.shrink();
    return SurfaceCard(
      onTap: () => context.push('/review'),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
            child: Icon(Icons.nightlight_round, size: 19, color: c.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.dailyReview, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(s.reviewIntro, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textMuted),
        ],
      ),
    );
  }
}
