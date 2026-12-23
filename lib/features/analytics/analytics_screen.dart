import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../app/l10n/strings.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(title: Text(s.analytics)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          if (state.profile.hasName || state.profile.hasPhoto)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  ProfileAvatar(profile: state.profile, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.analyticsFor} ${state.profileName}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(
                          DateFormat.yMMMMEEEEd(state.isArabic ? 'ar' : 'en').format(DateTime.now()),
                          style: TextStyle(fontSize: 11.5, color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _tab == i ? c.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(
                          [s.daily, s.weekly, s.monthly][i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _tab == i ? c.textPrimary : c.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_tab == 0) _daily(state, s, c),
          if (_tab == 1) _weekly(state, s, c),
          if (_tab == 2) _monthly(state, s, c),
        ],
      ),
    );
  }

  Widget _daily(AppState state, S s, AppPalette c) {
    final days = state.lastNDays(7);
    final values = days.map((d) => state.completionForDay(d) * 100).toList();
    final labels = days.map((d) => s.weekdayShortSunFirst[d.weekday % 7]).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SurfaceCard(
          child: Row(
            children: [
              ProgressRing(
                progress: state.completionRatio,
                size: 92,
                stroke: 9,
                child: Text('${state.completionPercent}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.today, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _line(c, s.completed, '${state.completedCount}'),
                    _line(c, s.remaining, '${state.remainingCount}'),
                    _line(c, s.planned, minutesLabel(state.plannedMinutesToday, arabic: s.isArabic)),
                    _line(c, s.actual, minutesLabel(state.completedPlannedMinutes, arabic: s.isArabic)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeader(title: s.consistency),
        SurfaceCard(child: MiniBars(values: values, labels: labels, color: c.primary)),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: StatTile(label: s.studyHours, value: (state.studyMinutesToday / 60).toStringAsFixed(1), unit: s.hours, icon: Icons.schedule_rounded, accent: c.primary)),
            const SizedBox(width: 10),
            Expanded(child: StatTile(label: s.lectureMinutes, value: '${state.lectureMinutesToday}', unit: s.minutes, icon: Icons.headphones_rounded, accent: const Color(0xFF56A8F5))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: StatTile(label: s.gym, value: '${state.gymMinutesToday}', unit: s.minutes, icon: Icons.fitness_center_rounded, accent: const Color(0xFFF0B45C))),
            const SizedBox(width: 10),
            Expanded(child: StatTile(label: s.reading, value: '${state.pagesToday}', unit: s.pagesRead, icon: Icons.menu_book_rounded, accent: const Color(0xFFE86FA6))),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(title: s.insights),
        _insights(state, s, c),
      ],
    );
  }

  Widget _weekly(AppState state, S s, AppPalette c) {
    final thisWeekStudy = state.studySessions
        .where((x) => x.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 6)))) >= 0)
        .fold<int>(0, (a, b) => a + b.minutes);
    final lastWeekStudy = state.studySessions
        .where((x) =>
            x.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 13)))) >= 0 &&
            x.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 7)))) < 0)
        .fold<int>(0, (a, b) => a + b.minutes);
    final quranDays = state.quranLogs
        .where((q) => q.completed && q.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 6)))) >= 0)
        .length;
    final gymSessions = state.workoutSessions
        .where((w) => w.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 6)))) >= 0)
        .length;
    final pages = state.readingSessions
        .where((r) => r.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 6)))) >= 0)
        .fold<int>(0, (a, b) => a + b.pages);
    final days = state.lastNDays(7);
    final values = days.map((d) => state.completionForDay(d) * 100).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.weekCompletion, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 14),
              MiniBars(values: values, labels: days.map((d) => s.weekdayShortSunFirst[d.weekday % 7]).toList()),
              const SizedBox(height: 12),
              Text(
                '${state.daysAtOrAbove(7, 0.6)}/7 ${s.days} ≥ 60%',
                style: TextStyle(fontSize: 12, color: c.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: StatTile(label: s.studyHours, value: (thisWeekStudy / 60).toStringAsFixed(1), unit: s.hours, icon: Icons.schedule_rounded, accent: c.primary)),
            const SizedBox(width: 10),
            Expanded(child: StatTile(label: s.quran, value: '$quranDays', unit: '/ 7', icon: Icons.mosque_rounded, accent: c.success)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: StatTile(label: s.lectureMinutes, value: '${state.lectureMinutesWeek}', unit: s.minutes, icon: Icons.headphones_rounded, accent: const Color(0xFF56A8F5))),
            const SizedBox(width: 10),
            Expanded(child: StatTile(label: s.gymSessions, value: '$gymSessions', icon: Icons.fitness_center_rounded, accent: const Color(0xFFF0B45C))),
          ],
        ),
        const SizedBox(height: 10),
        StatTile(label: s.readingProgress, value: '$pages', unit: s.pagesRead, icon: Icons.menu_book_rounded, accent: const Color(0xFFE86FA6)),
        const SizedBox(height: 18),
        SectionHeader(title: s.insights),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                thisWeekStudy >= lastWeekStudy
                    ? (s.isArabic
                        ? 'دراستك تحسّنت مقارنة بالأسبوع الماضي (+${((thisWeekStudy - lastWeekStudy) / 60).toStringAsFixed(1)} س).'
                        : 'Your study time improved vs last week (+${((thisWeekStudy - lastWeekStudy) / 60).toStringAsFixed(1)} h).')
                    : (s.isArabic
                        ? 'دراستك أقل من الأسبوع الماضي (${((lastWeekStudy - thisWeekStudy) / 60).toStringAsFixed(1)} س). أسبوع جديد فرصة جديدة.'
                        : 'Study is down ${((lastWeekStudy - thisWeekStudy) / 60).toStringAsFixed(1)} h vs last week. A new week is a fresh start.'),
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 8),
              Text(
                s.isArabic
                    ? 'أتممت القرآن $quranDays أيام من ٧، و$gymSessions حصص جيم.'
                    : 'You completed Quran on $quranDays of 7 days and logged $gymSessions gym sessions.',
                style: TextStyle(fontSize: 12.5, height: 1.5, color: c.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _monthly(AppState state, S s, AppPalette c) {
    final studyHours = state.studySessions
            .where((x) => x.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 29)))) >= 0)
            .fold<int>(0, (a, b) => a + b.minutes) /
        60;
    final finishedBooks = state.books.where((b) => b.status == 'finished').length;
    final consistency = state.daysAtOrAbove(30, 0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: StatTile(label: s.studyHours, value: studyHours.toStringAsFixed(1), unit: s.hours, icon: Icons.schedule_rounded, accent: c.primary)),
            const SizedBox(width: 10),
            Expanded(child: StatTile(label: s.consistency, value: '$consistency', unit: '/ 30', icon: Icons.insights_rounded, accent: c.success)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: StatTile(label: s.booksCompleted, value: '$finishedBooks', icon: Icons.menu_book_rounded, accent: const Color(0xFFE86FA6))),
            const SizedBox(width: 10),
            Expanded(child: StatTile(label: s.mastered, value: '${state.masteredTopics}', icon: Icons.verified_outlined, accent: c.warning)),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeader(title: s.trends),
        ...state.habits.map((h) {
          final values = <String, double>{
            for (var i = 0; i < 30; i++)
              dateKey(DateTime.now().subtract(Duration(days: i))): (state.habitValue(
                        h.id,
                        dateKey(DateTime.now().subtract(Duration(days: i))),
                      ) /
                      (h.effectiveTarget <= 0 ? 1 : h.effectiveTarget))
                  .clamp(0.0, 1.0),
          };
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(appIcon(h.icon), size: 16, color: Color(h.color)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(h.name(s.isArabic), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
                      Text('${state.habitDaysMet(h, 30)}/30', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Heatmap(days: state.lastNDays(30), values: values, color: Color(h.color)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _line(AppPalette c, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: c.textMuted)),
            const Spacer(),
            Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _insights(AppState state, S s, AppPalette c) {
    final insights = <String>[];
    final quranDays = state.habitDaysMet(state.habits.firstWhere((h) => h.key == 'quran', orElse: () => state.habits.first), 7);
    if (state.habits.isNotEmpty) {
      insights.add(s.isArabic
          ? 'أتممت هدف القرآن $quranDays أيام هذا الأسبوع.'
          : 'You met your Quran goal on $quranDays days this week.');
    }
    if (state.revisionTopics > 0) {
      insights.add(s.isArabic
          ? 'لديك ${s.topicCount(state.revisionTopics)} تحتاج مراجعة.'
          : 'You have ${s.topicCount(state.revisionTopics)} flagged for revision.');
    }
    final pending = state.todayActivities.where((a) => state.statusOf(a.id) == ActivityStatus.notStarted).length;
    insights.add(s.isArabic
        ? 'متبقٍ $pending أنشطة اليوم. ابدأ بالأقرب.'
        : '$pending activities left today. Start with the nearest one.');
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in insights)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5, right: 8, left: 2),
                    child: Container(width: 5, height: 5, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle)),
                  ),
                  Expanded(child: Text(line, style: const TextStyle(fontSize: 12.5, height: 1.45))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
