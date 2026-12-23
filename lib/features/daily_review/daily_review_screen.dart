import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class DailyReviewScreen extends ConsumerStatefulWidget {
  const DailyReviewScreen({super.key});

  @override
  ConsumerState<DailyReviewScreen> createState() => _DailyReviewScreenState();
}

class _DailyReviewScreenState extends ConsumerState<DailyReviewScreen> {
  int _rating = 3;
  final _accomplished = TextEditingController();
  final _failed = TextEditingController();
  final _obstacle = TextEditingController();
  final _achievement = TextEditingController();
  final _improve = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    for (final c in [_accomplished, _failed, _obstacle, _achievement, _improve]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (!_seeded) {
      final existing = state.reviewToday;
      if (existing != null) {
        _rating = existing.productivity;
        _accomplished.text = existing.accomplished;
        _failed.text = existing.failed;
        _obstacle.text = existing.obstacle;
        _achievement.text = existing.achievement;
        _improve.text = existing.improve;
      }
      _seeded = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.dailyReview),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text(s.skipForNow),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          if (state.profile.hasName || state.profile.hasPhoto)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  ProfileAvatar(profile: state.profile, size: 44, ring: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.reviewFor, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(
                          state.hasProfileName ? state.profileName : DateFormat.yMMMMEEEEd(state.isArabic ? 'ar' : 'en').format(DateTime.now()),
                          style: TextStyle(fontSize: 11.5, color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.summary, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                _row(c, s.plannedVsDone, '${state.completedCount} / ${state.progressActivities.length}'),
                _row(c, s.study, minutesLabel(state.studyMinutesToday, arabic: s.isArabic)),
                _row(c, s.quran, '${state.quranToday?.juz ?? 0} ${s.juz}'),
                _row(c, s.lectureMinutes, minutesLabel(state.lectureMinutesToday, arabic: s.isArabic)),
                _row(c, s.gym, minutesLabel(state.gymMinutesToday, arabic: s.isArabic)),
                _row(c, s.reading, '${state.pagesToday} ${s.pagesRead}'),
                _row(c, s.tasks, '${state.tasks.where((t) => t.done).length}'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(s.productivity, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: List.generate(5, (i) {
              final value = i + 1;
              final selected = value <= _rating;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _rating = value),
                  child: Container(
                    height: 46,
                    margin: EdgeInsetsDirectional.only(end: i == 4 ? 0 : 8),
                    decoration: BoxDecoration(
                      color: selected ? c.primary.withValues(alpha: 0.16) : c.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: selected ? c.primary : c.border),
                    ),
                    child: Icon(
                      Icons.star_rounded,
                      size: 20,
                      color: selected ? c.primary : c.border,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          LabeledField(label: s.accomplished, child: TextField(controller: _accomplished, maxLines: 2)),
          LabeledField(label: s.failedToComplete, child: TextField(controller: _failed, maxLines: 2)),
          LabeledField(label: s.obstacle, child: TextField(controller: _obstacle, maxLines: 2)),
          LabeledField(label: s.biggestAchievement, child: TextField(controller: _achievement, maxLines: 2)),
          LabeledField(label: s.improveTomorrow, child: TextField(controller: _improve, maxLines: 2)),
          FilledButton(
            onPressed: () async {
              await ref.read(appStoreProvider.notifier).saveReview(DailyReview(
                    id: state.reviewToday?.id ?? 0,
                    date: dateKey(DateTime.now()),
                    productivity: _rating,
                    accomplished: _accomplished.text.trim(),
                    failed: _failed.text.trim(),
                    obstacle: _obstacle.text.trim(),
                    achievement: _achievement.text.trim(),
                    improve: _improve.text.trim(),
                  ));
              if (context.mounted) {
                showSnack(context, s.reviewSaved);
                context.pop();
              }
            },
            child: Text(s.saveReview),
          ),
        ],
      ),
    );
  }

  Widget _row(AppPalette c, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 12.5, color: c.textMuted)),
            const Spacer(),
            Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
