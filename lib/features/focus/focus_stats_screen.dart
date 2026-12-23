import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';
import 'focus_stats.dart';

/// Focus statistics, all of it from the person's own focus sessions. When there
/// is nothing to show it says so instead of drawing a chart of zeros.
class FocusStatsScreen extends ConsumerStatefulWidget {
  const FocusStatsScreen({super.key, this.initialSessions});

  /// Sessions to start from. The screen loads them itself in the app; a test
  /// passes them in so it does not have to wait on real database I/O.
  final List<FocusSession>? initialSessions;

  @override
  ConsumerState<FocusStatsScreen> createState() => _FocusStatsScreenState();
}

enum _Range { today, week, month, custom }

class _FocusStatsScreenState extends ConsumerState<FocusStatsScreen> {
  _Range _range = _Range.today;
  DateTimeRange? _custom;
  List<FocusSession>? _all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final given = widget.initialSessions;
    if (given != null) {
      _all = given;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final all = await ref.read(repositoryProvider).allFocusSessions();
      if (mounted) {
        setState(() {
          _all = all;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _all = const [];
          _loading = false;
        });
      }
    }
  }

  ({DateTime start, DateTime end}) get _window {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_range) {
      case _Range.today:
        return (start: today, end: today);
      case _Range.week:
        return (start: today.subtract(Duration(days: today.weekday - 1)), end: today);
      case _Range.month:
        return (start: DateTime(today.year, today.month, 1), end: today);
      case _Range.custom:
        final r = _custom;
        if (r == null) return (start: today, end: today);
        return (start: r.start, end: r.end);
    }
  }

  String _rangeLabel(S s) => switch (_range) {
        _Range.today => s.statsToday,
        _Range.week => s.statsWeek,
        _Range.month => s.statsMonth,
        _Range.custom => s.statsCustom,
      };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final store = ref.watch(appStoreProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.focusStats)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : store.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('${s.error}\n$e')),
              data: (state) {
                final all = _all ?? const <FocusSession>[];
                final w = _window;
                final sessions = FocusStats.within(all, w.start, w.end);
                final stats = FocusStats(sessions: sessions, activities: state.activities);
                final lifetime = FocusStats(sessions: all, activities: state.activities);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 40),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final r in _Range.values)
                          ChoiceChip(
                            label: Text(
                              switch (r) {
                                _Range.today => s.statsToday,
                                _Range.week => s.statsWeek,
                                _Range.month => s.statsMonth,
                                _Range.custom => s.statsCustom,
                              },
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            selected: _range == r,
                            onSelected: (_) async {
                              if (r == _Range.custom) {
                                final picked = await showDateRangePicker(
                                  context: context,
                                  firstDate: DateTime(2024),
                                  lastDate: DateTime.now(),
                                  initialDateRange: _custom,
                                );
                                if (picked == null) return;
                                setState(() {
                                  _custom = picked;
                                  _range = _Range.custom;
                                });
                              } else {
                                setState(() => _range = r);
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_range == _Range.custom && _custom != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '${dateKey(_custom!.start)}  →  ${dateKey(_custom!.end)}',
                          style: TextStyle(fontSize: 12, color: c.textMuted),
                        ),
                      ),
                    // The first question is not "how long did I focus" but
                    // "am I keeping to my day", so the plan comes first.
                    SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.statsPlanToday, style: TextStyle(fontSize: 12, color: c.textMuted)),
                                    const SizedBox(height: 6),
                                    Text(
                                      s.statsBlocksDone(state.completedCount, state.progressActivities.length),
                                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      s.statsBlocksLeft(state.remainingCount, state.plannedMinutesToday),
                                      style: TextStyle(fontSize: 12, color: c.textMuted),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      s.statsYesterdayBlocks(
                                        _blocksDoneOn(state, DateTime.now().subtract(const Duration(days: 1))),
                                        state.progressActivities.length,
                                      ),
                                      style: TextStyle(fontSize: 11.5, color: c.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              ProgressRing(
                                progress: state.completionRatio,
                                size: 82,
                                stroke: 9,
                                child: Text(
                                  '${state.completionPercent}%',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionHeader(title: s.statsThisWeek),
                    SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _WeekBars(
                            values: [
                              for (var i = 6; i >= 0; i--)
                                _weekRatio(state, DateTime.now().subtract(Duration(days: i))),
                            ],
                            labels: [
                              for (var i = 6; i >= 0; i--)
                                _weekday(DateTime.now().subtract(Duration(days: i)), s.isArabic),
                            ],
                            color: c.primary,
                          ),
                          const SizedBox(height: 8),
                          Text(_weekLine(s, state), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SurfaceCard(
                      child: Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded, size: 18, color: c.warning),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.statsStreakLine(_streak(state, all), _daysTouched(state, all, 7)),
                              style: const TextStyle(fontSize: 12.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (all.isEmpty)
                      EmptyState(
                        icon: Icons.insights_rounded,
                        title: s.focusStatsEmpty,
                        subtitle: s.focusStatsEmptyBody,
                      )
                    else ...[
                      // Today / range totals, with yesterday for comparison.
                      SurfaceCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_rangeLabel(s),
                                      style: TextStyle(fontSize: 12, color: c.textMuted)),
                                  const SizedBox(height: 6),
                                  Text(
                                    s.focusMinutesShort(stats.totalMinutes),
                                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.focusSessionCount(stats.count),
                                    style: TextStyle(fontSize: 12, color: c.textMuted),
                                  ),
                                  if (_range == _Range.today) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _yesterdayLine(s, all, stats.totalMinutes),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        height: 1.5,
                                        color: _yesterdayColor(c, all, stats.totalMinutes),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            ProgressRing(
                              progress: stats.totalMinutes == 0
                                  ? 0
                                  : (stats.totalMinutes / 120).clamp(0.0, 1.0),
                              size: 82,
                              stroke: 9,
                              child: Text(
                                '${stats.totalMinutes}',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (stats.isEmpty) ...[
                        const SizedBox(height: 16),
                        EmptyState(icon: Icons.hourglass_empty_rounded, title: s.focusStatsRangeEmpty),
                      ] else ...[
                        const SizedBox(height: 18),
                        SectionHeader(title: s.statsByTask),
                        SurfaceCard(
                          child: Column(
                            children: [
                              for (final entry in (stats.byActivity.toList()
                                    ..sort((a, b) => _daysDone(state, a.key, 7).compareTo(_daysDone(state, b.key, 7)))))

                                _TaskRankRow(
                                  title: stats.activityName(entry.key, s.isArabic),
                                  minutes: entry.value,
                                  ratio: stats.totalMinutes == 0
                                      ? 0
                                      : entry.value / stats.totalMinutes,
                                  minuteLabel: s.focusMinutesShort,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SectionHeader(title: s.statsByHour),
                        SurfaceCard(
                          child: stats.totalMinutes == 0
                              ? Text(s.statsNoSessionsYet, style: TextStyle(fontSize: 12, color: c.textMuted))
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    MiniBars(
                                      values: stats.byHour.map((v) => v.toDouble()).toList(),
                                      // The axis is drawn under the chart: 24
                                      // slots are too narrow to hold a label.
                                      labels: const [],
                                      color: c.primary,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        for (final h in const [0, 6, 12, 18, 23])
                                          Text(_hourLabel(h, s.isArabic),
                                              style: TextStyle(fontSize: 10.5, color: c.textMuted)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      s.statsPeakHour(
                                        _hourLabel(_peakHour(stats.byHour), s.isArabic),
                                        stats.byHour.isEmpty ? 0 : stats.byHour.reduce((a, b) => a > b ? a : b),
                                      ),
                                      style: TextStyle(fontSize: 11.5, color: c.textMuted),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 18),
                        SectionHeader(title: s.statsTrend),
                        SurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MiniBars(
                                values: FocusStats.monthlyTrend(all, DateTime.now())
                                    .map((v) => v.toDouble())
                                    .toList(),
                                labels: FocusStats.monthLabels(DateTime.now(), arabic: s.isArabic),
                                color: c.success,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.statsPeakMonth(
                                  _peakMonthLabel(all, s.isArabic),
                                  (FocusStats.monthlyTrend(all, DateTime.now()).reduce((a, b) => a > b ? a : b) / 60)
                                      .toStringAsFixed(1),
                                ),
                                style: TextStyle(fontSize: 11.5, color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SectionHeader(title: s.statsSinceStart),
                        Row(
                          children: [
                            Expanded(
                              child: StatTile(
                                label: s.statsAllTime,
                                value: s.focusSessionCount(lifetime.count),
                                icon: Icons.repeat_rounded,
                                accent: c.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StatTile(
                                label: s.statsTotalHours,
                                value: lifetime.totalHours.toStringAsFixed(1),
                                icon: Icons.schedule_rounded,
                                accent: c.success,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StatTile(
                                label: s.statsBest,
                                value: lifetime.best == null ? '—' : '${lifetime.best!.minutes}',
                                unit: lifetime.best == null ? null : s.minutesUnit,
                                icon: Icons.emoji_events_outlined,
                                accent: c.warning,
                              ),
                            ),
                          ],
                        ),
                        if (lifetime.best != null)
                          Text(
                            s.statsBestOn(lifetime.best!.date),
                            style: TextStyle(fontSize: 11.5, color: c.textMuted),
                          ),
                        const SizedBox(height: 18),
                        SectionHeader(title: s.statsSessionsInRange),
                        SurfaceCard(
                          child: Column(
                            children: [
                              if (sessions.isEmpty)
                                Text(s.statsNoSessionsYet, style: TextStyle(fontSize: 12, color: c.textMuted))
                              else
                                for (final f in (sessions.toList()
                                      ..sort((a, b) => b.startedAt.compareTo(a.startedAt))))
                                  _SessionRow(
                                    title: _rtl(stats.activityName(f.activityId, s.isArabic)),
                                    when: DateTime.tryParse(f.startedAt) ?? DateTime.now(),
                                    minutes: f.minutes,
                                    minuteLabel: s.focusMinutesShort,
                                  ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.statsFromSessions,
                          style: TextStyle(fontSize: 11, height: 1.4, color: c.textMuted),
                        ),
                      ],
                    ],
                  ],
                );
              },
            ),
    );
  }


  /// Blocks finished on a given day, from the day logs.
  int _blocksDoneOn(AppState state, DateTime day) {
    final key = dateKey(day);
    final ids = state.progressActivities.map((a) => a.id).toSet();
    return state.activityLogHistory
        .where((l) => l.date == key && l.status == ActivityStatus.completed && ids.contains(l.activityId))
        .map((l) => l.activityId)
        .toSet()
        .length;
  }

  String _weekday(DateTime d, bool arabic) {
    const ar = ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
    const en = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    return (arabic ? ar : en)[d.weekday - 1];
  }

  /// Days in a row with at least one finished block or one focus session.
  int _streak(AppState state, List<FocusSession> all) {
    var streak = 0;
    for (var i = 0; i < 400; i++) {
      final day = DateTime.now().subtract(Duration(days: i));
      final key = dateKey(day);
      final done = _blocksDoneOn(state, day);
      final focused = all.any((f) => f.date == key && f.minutes > 0);
      if (done > 0 || focused) {
        streak++;
      } else if (i == 0) {
        continue; // today may simply not have started yet
      } else {
        break;
      }
    }
    return streak;
  }

  int _daysTouched(AppState state, List<FocusSession> all, int days) {
    var touched = 0;
    for (var i = 0; i < days; i++) {
      final day = DateTime.now().subtract(Duration(days: i));
      final key = dateKey(day);
      if (_blocksDoneOn(state, day) > 0 || all.any((f) => f.date == key && f.minutes > 0)) touched++;
    }
    return touched;
  }

  /// «١٢ ص», «٦ م» — the clock he reads, not a 24-hour number to translate.
  String _hourLabel(int hour, bool arabic) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    if (arabic) return '$h12 ${hour < 12 ? 'ص' : 'م'}';
    return '$h12${hour < 12 ? 'am' : 'pm'}';
  }

  double _weekRatio(AppState state, DateTime day) {
    final total = state.progressActivities.length;
    if (total == 0) return 0;
    return (_blocksDoneOn(state, day) / total).clamp(0.0, 1.0);
  }

  String _weekLine(S s, AppState state) {
    var bestDay = DateTime.now();
    var worstDay = DateTime.now();
    var best = -1.0;
    var worst = 2.0;
    for (var i = 6; i >= 0; i--) {
      final day = DateTime.now().subtract(Duration(days: i));
      final ratio = _weekRatio(state, day);
      if (ratio > best) {
        best = ratio;
        bestDay = day;
      }
      if (ratio < worst) {
        worst = ratio;
        worstDay = day;
      }
    }
    if (best <= 0) return s.statsStreakNone;
    final bestText = s.statsWeekBest(_weekday(bestDay, s.isArabic), (best * 100).round());
    final worstText = s.statsWeekWorst(_weekday(worstDay, s.isArabic), (worst * 100).round());
    return '$bestText\n$worstText';
  }

  int _daysDone(AppState state, int activityId, int days) {
    var count = 0;
    for (var i = 0; i < days; i++) {
      final key = dateKey(DateTime.now().subtract(Duration(days: i)));
      final hit = state.activityLogHistory
          .any((l) => l.activityId == activityId && l.date == key && l.status == ActivityStatus.completed);
      if (hit) count++;
    }
    return count;
  }

  int _peakHour(List<int> byHour) {
    if (byHour.isEmpty) return 0;
    var best = 0;
    for (var h = 1; h < byHour.length; h++) {
      if (byHour[h] > byHour[best]) best = h;
    }
    return best;
  }

  String _peakMonthLabel(List<FocusSession> all, bool arabic) {
    final months = FocusStats.monthLabels(DateTime.now(), arabic: arabic);
    final values = FocusStats.monthlyTrend(all, DateTime.now());
    if (values.isEmpty) return '—';
    var best = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[best]) best = i;
    }
    return best < months.length ? months[best] : '—';
  }

  /// Two figures side by side, then the comparison in words. A sentence like
  /// "0 vs yesterday (25)" leaves the reader guessing which number is today.
  String _yesterdayLine(S s, List<FocusSession> all, int todayMinutes) {
    final yesterday = FocusStats.minutesOn(
        all, DateTime.now().subtract(const Duration(days: 1)));
    final head = s.statsTodayVsYesterday(todayMinutes, yesterday);
    if (yesterday == 0 && todayMinutes == 0) return head;
    final diff = todayMinutes - yesterday;
    final tail = diff >= 0 ? s.statsDeltaUp(diff) : s.statsDeltaDown(-diff);
    return '$head\n$tail';
  }

  Color _yesterdayColor(AppPalette c, List<FocusSession> all, int todayMinutes) {
    final yesterday = FocusStats.minutesOn(
        all, DateTime.now().subtract(const Duration(days: 1)));
    if (yesterday == 0 && todayMinutes == 0) return c.textMuted;
    return todayMinutes >= yesterday ? c.success : c.warning;
  }
}

/// One line of the "where the time went" ranking. The activity title gets the
/// full width, and anything after a dash goes to its own second line, so a name
/// is never cut in the middle of a word to make room for a bar.
class _TaskRankRow extends StatelessWidget {
  const _TaskRankRow({
    required this.title,
    required this.minutes,
    required this.ratio,
    required this.minuteLabel,
  });

  final String title;
  final int minutes;
  final double ratio;
  final String Function(int) minuteLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // "دراسة عميقة — C# / .NET" -> name on the first line, the rest below.
    final split = title.split(RegExp(r'\s+[—–-]\s+'));
    final name = split.first;
    final detail = split.length > 1 ? split.sublist(1).join(' — ') : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                minuteLabel(minutes),
                style: TextStyle(fontSize: 11.5, color: c.textMuted),
              ),
            ],
          ),
          if (detail.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: c.textMuted),
              ),
            ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: c.surfaceAlt,
              color: c.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps mixed Arabic/Latin text in an RTL isolate so a full stop or a dash
/// inside a Latin run cannot jump to the wrong end of the line.
String _rtl(String text) => '\u2067$text\u2069';

/// One session behind the numbers: when, what, how long.
class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.title,
    required this.when,
    required this.minutes,
    required this.minuteLabel,
  });

  final String title;
  final DateTime when;
  final int minutes;
  final String Function(int) minuteLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final two = (int v) => v.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              '${two(when.day)}/${two(when.month)}  ${two(when.hour)}:${two(when.minute)}',
              style: TextStyle(fontSize: 11, color: c.textMuted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 8),
          Text(minuteLabel(minutes), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
        ],
      ),
    );
  }
}

/// Seven days against the plan, with the value written on each bar so no bar
/// has to be guessed from its height.
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.values, required this.labels, required this.color});

  final List<double> values;
  final List<String> labels;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${(values[i] * 100).round()}%',
                        style: TextStyle(fontSize: 9.5, color: c.textMuted)),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: values[i] == 0 ? 0.03 : values[i],
                          child: Container(
                            decoration: BoxDecoration(
                              color: values[i] == 0 ? c.surfaceAlt : color.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(labels[i], style: TextStyle(fontSize: 10, color: c.textMuted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
