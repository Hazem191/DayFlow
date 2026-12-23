import 'package:flutter_test/flutter_test.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/state/app_store.dart';

AppState emptyState({
  List<Activity> activities = const [],
  Map<int, ActivityLog> logs = const {},
  List<Habit> habits = const [],
  List<HabitLog> habitLogs = const [],
}) {
  return AppState(
    settings: const {'locale': 'en'},
    categories: const [],
    activities: activities,
    todayLogs: logs,
    activityLogHistory: logs.values.toList(),
    habits: habits,
    habitLogs: habitLogs,
    subjects: const [],
    topics: const [],
    studySessions: const [],
    books: const [],
    readingSessions: const [],
    quranLogs: const [],
    lectureSessions: const [],
    workoutSessions: const [],
    sleepLogs: const [],
    reviews: const [],
    tasks: const [],
    reminders: const [],
  );
}

Activity act(int id, int start, int duration, {String category = 'study', bool fixed = false}) => Activity(
      id: id,
      title: 'A$id',
      category: category,
      startMin: start,
      durationMin: duration,
      createdDate: dateKey(DateTime.now()),
      isFixed: fixed,
    );

void main() {
  group('date helpers', () {
    test('dateKey pads and round-trips', () {
      expect(dateKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(parseDateKey('2026-01-05'), DateTime(2026, 1, 5));
    });

    test('timeLabel formats 12-hour clock', () {
      expect(timeLabel(0), '12:00 AM');
      expect(timeLabel(13 * 60 + 5), '1:05 PM');
      expect(timeLabel(12 * 60), '12:00 PM');
    });
  });

  group('recurrence', () {
    final monday = DateTime(2026, 12, 7);
    test('weekdays matches Monday but not Saturday', () {
      expect(recurrenceMatches(Recurrence.weekdays, monday, null), isTrue);
      expect(recurrenceMatches(Recurrence.weekdays, DateTime(2026, 12, 12), null), isFalse);
    });
    test('weekends matches Saturday only', () {
      expect(recurrenceMatches(Recurrence.weekends, DateTime(2026, 12, 12), null), isTrue);
      expect(recurrenceMatches(Recurrence.weekends, monday, null), isFalse);
    });
    test('once only matches its creation date', () {
      expect(recurrenceMatches(Recurrence.once, monday, '2026-12-07'), isTrue);
      expect(recurrenceMatches(Recurrence.once, monday, '2026-12-08'), isFalse);
    });
  });

  group('daily progress', () {
    test('completion ignores breaks and disabled activities', () {
      final state = emptyState(
        activities: [act(1, 480, 60), act(2, 600, 30), act(3, 700, 15, category: 'break')],
        logs: {
          1: ActivityLog(id: 0, activityId: 1, date: dateKey(DateTime.now()), status: ActivityStatus.completed),
        },
      );
      expect(state.progressActivities.length, 2);
      expect(state.completedCount, 1);
      expect(state.completionPercent, 50);
    });

    test('next activity skips completed ones', () {
      final state = emptyState(
        activities: [act(1, 60, 30), act(2, 120, 30)],
        logs: {
          1: ActivityLog(id: 0, activityId: 1, date: dateKey(DateTime.now()), status: ActivityStatus.completed),
        },
      );
      expect(state.nextActivity?.id, 2);
    });

    test('conflicts detect overlap only', () {
      final state = emptyState(activities: [act(1, 480, 60), act(2, 500, 30), act(3, 600, 30)]);
      expect(state.conflicts.length, 1);
      expect(state.conflicts.first.map((a) => a.id).toSet(), {1, 2});
    });
  });

  group('habits', () {
    final habit = Habit(
      id: 1,
      key: 'quran',
      nameEn: 'Quran',
      nameAr: 'القرآن',
      type: HabitType.quantity,
      target: 1,
      unitEn: 'Juz',
      unitAr: 'جزء',
      icon: 'quran',
      color: 0xFF4CC38A,
    );

    test('partial progress is preserved', () {
      final state = emptyState(
        habits: [habit],
        habitLogs: [HabitLog(habitId: 1, date: dateKey(DateTime.now()), value: 0.5)],
      );
      expect(state.habitToday(1), 0.5);
      expect(state.habitRatio(habit), 0.5);
    });

    test('streak counts consecutive completed days', () {
      final now = DateTime.now();
      final state = emptyState(
        habits: [habit],
        habitLogs: [
          for (var i = 0; i < 3; i++) HabitLog(habitId: 1, date: dateKey(now.subtract(Duration(days: i))), value: 1),
        ],
      );
      expect(state.habitStreak(habit), 3);
    });

    test('temporary target override applies for today only', () {
      final state = emptyState(
        habits: [habit.copyWith(todayTarget: 0.5)],
        habitLogs: [HabitLog(habitId: 1, date: dateKey(DateTime.now()), value: 0.5)],
      );
      expect(state.habitRatio(state.habits.first), 1.0);
      expect(habit.target, 1.0);
    });
  });
}
