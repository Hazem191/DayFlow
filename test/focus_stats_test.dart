import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/features/focus/focus_stats.dart';
import 'package:flutter_test/flutter_test.dart';

/// The focus statistics maths, checked against hand-computed numbers.
void main() {
  FocusSession s(int id, int activityId, String date, int minutes, {String? startedAt}) => FocusSession(
        id: id,
        activityId: activityId,
        date: date,
        minutes: minutes,
        startedAt: startedAt ?? '${date}T09:00:00.000',
        completed: true,
      );

  final activity = Activity(
    id: 7,
    title: 'قراءة',
    category: 'reading',
    startMin: 600,
    durationMin: 30,
    createdDate: '2026-01-01',
  );

  final sessions = [
    s(1, 7, '2026-12-11', 25, startedAt: '2026-12-11T09:30:00.000'),
    s(2, 9, '2026-12-11', 15, startedAt: '2026-12-11T14:10:00.000'),
    s(3, 7, '2026-12-12', 50, startedAt: '2026-12-12T21:00:00.000'),
    s(4, 7, '2026-12-13', 25, startedAt: '2026-12-13T08:05:00.000'),
  ];

  test('range filtering is inclusive of both days', () {
    final today = FocusStats.within(sessions, DateTime(2026, 12, 13), DateTime(2026, 12, 13));
    expect(today.length, 1);
    expect(today.first.minutes, 25);

    final week = FocusStats.within(sessions, DateTime(2026, 12, 11), DateTime(2026, 12, 13));
    expect(week.length, 4);
    expect(week.fold<int>(0, (a, b) => a + b.minutes), 115);
  });

  test('totals, count, hours and the longest session', () {
    final stats = FocusStats(
      sessions: FocusStats.within(sessions, DateTime(2026, 12, 11), DateTime(2026, 12, 13)),
      activities: [activity],
    );
    expect(stats.count, 4);
    expect(stats.totalMinutes, 115);
    expect(stats.totalHours, closeTo(1.9166, 0.001));
    expect(stats.best!.minutes, 50);
    expect(stats.best!.date, '2026-12-12');
  });

  test('ranking by task is biggest first and names known activities', () {
    final stats = FocusStats(sessions: sessions, activities: [activity]);
    final ranked = stats.byActivity;
    expect(ranked.first.key, 7);
    expect(ranked.first.value, 100); // 25 + 50 + 25
    expect(ranked[1].key, 9);
    expect(ranked[1].value, 15);
    expect(stats.activityName(7, true), 'قراءة');
    expect(stats.activityName(9, true), 'مهمة محذوفة'); // not in the list
  });

  test('hour buckets follow the session start time', () {
    final stats = FocusStats(sessions: sessions, activities: [activity]);
    final hours = stats.byHour;
    expect(hours.length, 24);
    expect(hours[9], 25);
    expect(hours[14], 15);
    expect(hours[21], 50);
    expect(hours[8], 25);
    expect(hours.fold<int>(0, (a, b) => a + b), 115);
  });

  test('monthly trend covers the last six months including empty ones', () {
    final trend = FocusStats.monthlyTrend(sessions, DateTime(2026, 12, 13));
    expect(trend.length, 6);
    expect(trend.last, 115); // December
    expect(trend.take(5).every((v) => v == 0), isTrue);
  });

  test('an empty set reports zero rather than inventing numbers', () {
    final stats = FocusStats(sessions: const [], activities: [activity]);
    expect(stats.isEmpty, isTrue);
    expect(stats.totalMinutes, 0);
    expect(stats.best, isNull);
    expect(stats.byActivity, isEmpty);
    expect(FocusStats.minutesOn(const [], DateTime(2026, 12, 13)), 0);
  });
}
