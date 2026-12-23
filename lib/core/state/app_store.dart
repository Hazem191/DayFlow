import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/strings.dart';
import '../db/app_database.dart';
import '../models/models.dart';
import '../repo/repository.dart';
import '../services/profile_photo.dart';

/// Injected in `main()` after the database is opened.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('database not initialised'));
final repositoryProvider = Provider<Repository>((ref) => Repository(ref.watch(databaseProvider)));

final appStoreProvider = AsyncNotifierProvider<AppStore, AppState>(AppStore.new);

final stringsProvider = Provider<S>((ref) {
  final locale = ref.watch(appStoreProvider.select((v) => v.valueOrNull?.settings['locale'] ?? 'en'));
  return S(locale == 'ar');
});

/// Everything the UI needs, loaded once per mutation. Small local data set.
class AppState {
  AppState({
    required this.settings,
    required this.categories,
    required this.activities,
    required this.todayLogs,
    required this.activityLogHistory,
    required this.habits,
    required this.habitLogs,
    required this.subjects,
    required this.topics,
    required this.studySessions,
    required this.books,
    required this.readingSessions,
    required this.quranLogs,
    required this.lectureSessions,
    required this.workoutSessions,
    required this.sleepLogs,
    required this.reviews,
    required this.tasks,
    required this.reminders,
    this.profile = Profile.empty,
  });

  final Map<String, String> settings;
  final List<CategoryDef> categories;
  final List<Activity> activities;
  final Map<int, ActivityLog> todayLogs;
  final List<ActivityLog> activityLogHistory;
  final List<Habit> habits;
  final List<HabitLog> habitLogs;
  final List<Subject> subjects;
  final List<Topic> topics;
  final List<StudySession> studySessions;
  final List<Book> books;
  final List<ReadingSession> readingSessions;
  final List<QuranLog> quranLogs;
  final List<LectureSession> lectureSessions;
  final List<WorkoutSession> workoutSessions;
  final List<SleepLog> sleepLogs;
  final List<DailyReview> reviews;
  final List<Task> tasks;
  final List<Reminder> reminders;
  final Profile profile;

  // --------------------------------------------------------------- settings
  bool get isArabic => (settings['locale'] ?? 'en') == 'ar';
  bool get onboarded => settings['onboarded'] == '1';
  ThemeMode get themeMode => switch (settings['theme']) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
  int get wakeMin => int.tryParse(settings['wake_min'] ?? '') ?? 300;
  int get bedMin => int.tryParse(settings['bed_min'] ?? '') ?? 1320;
  int get studyTargetMin => int.tryParse(settings['study_target_min'] ?? '') ?? 240;
  int get readingGoal => int.tryParse(settings['reading_goal'] ?? '') ?? 20;
  bool get notificationsOn => (settings['notifications'] ?? '1') == '1';
  bool get countBreaks => (settings['count_breaks'] ?? '0') == '1';
  Set<int> get gymDays => (settings['gym_days'] ?? '1,3,5,6')
      .split(',')
      .where((e) => e.isNotEmpty)
      .map(int.parse)
      .toSet();
  String get planStart => settings['plan_start'] ?? dateKey(DateTime.now());

  String get profileName => profile.name.trim();
  bool get hasProfileName => profile.hasName;

  // ------------------------------------------------------------------ dates
  DateTime get today => DateTime.now();
  String get todayKey => dateKey(DateTime.now());

  /// Activities that belong to [day], after recurrence and enable filters.
  List<Activity> activitiesOn(DateTime day) {
    final list = activities
        .where((a) => a.enabled && recurrenceMatches(a.recurrence, day, a.createdDate))
        .toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    return list;
  }

  List<Activity> get todayActivities => activitiesOn(today);

  bool countsForProgress(Activity a) {
    if (countBreaks) return true;
    return a.category != 'break' && a.category != 'sleep';
  }

  List<Activity> get progressActivities => todayActivities.where(countsForProgress).toList();

  ActivityStatus statusOf(int activityId) =>
      todayLogs[activityId]?.status ?? ActivityStatus.notStarted;

  ActivityLog? logOf(int activityId) => todayLogs[activityId];

  int get completedCount => progressActivities
      .where((a) => statusOf(a.id) == ActivityStatus.completed)
      .length;

  int get remainingCount => progressActivities.length - completedCount;

  double get completionRatio {
    final list = progressActivities;
    if (list.isEmpty) return 0;
    return completedCount / list.length;
  }

  int get completionPercent => (completionRatio * 100).round();

  /// Completion ratio for any past day, from recorded logs.
  double completionForDay(DateTime day) {
    final key = dateKey(day);
    final acts = activitiesOn(day).where(countsForProgress).toList();
    if (acts.isEmpty) return 0;
    var done = 0;
    for (final a in acts) {
      final log = activityLogHistory.where((l) => l.activityId == a.id && l.date == key).firstOrNull;
      if (log != null && log.status == ActivityStatus.completed) done++;
    }
    return done / acts.length;
  }

  /// Days in the window that reached [threshold] completion.
  int daysAtOrAbove(int days, double threshold) {
    var count = 0;
    for (var i = 0; i < days; i++) {
      final d = DateTime.now().subtract(Duration(days: i));
      if (completionForDay(d) >= threshold) count++;
    }
    return count;
  }

  /// "What's next?" — the next incomplete activity at or after now, else the earliest incomplete one.
  Activity? get nextActivity {
    final now = nowMinutes();
    final pending = todayActivities.where((a) {
      final s = statusOf(a.id);
      return s != ActivityStatus.completed && s != ActivityStatus.skipped;
    }).toList();
    if (pending.isEmpty) return null;
    final upcoming = pending.where((a) => a.endMin > now).toList();
    if (upcoming.isNotEmpty) return upcoming.first;
    return pending.last;
  }

  /// Overlapping activities for today, as pairs.
  List<List<Activity>> get conflicts {
    final list = todayActivities;
    final out = <List<Activity>>[];
    for (var i = 0; i < list.length; i++) {
      for (var j = i + 1; j < list.length; j++) {
        final a = list[i], b = list[j];
        if (a.startMin < b.endMin && b.startMin < a.endMin) out.add([a, b]);
      }
    }
    return out;
  }

  CategoryDef? categoryOf(String key) {
    for (final c in categories) {
      if (c.key == key) return c;
    }
    return categories.isEmpty ? null : categories.last;
  }

  // ----------------------------------------------------------------- habits
  double habitValue(int habitId, String date) {
    for (final l in habitLogs) {
      if (l.habitId == habitId && l.date == date) return l.value;
    }
    return 0;
  }

  double habitToday(int habitId) => habitValue(habitId, todayKey);

  double habitRatio(Habit h) {
    final t = h.effectiveTarget;
    if (t <= 0) return 0;
    return (habitToday(h.id) / t).clamp(0.0, 1.0);
  }

  /// Consecutive days meeting the target, ending today (or yesterday if today is unfinished).
  int habitStreak(Habit h) {
    var streak = 0;
    var day = DateTime.now();
    if (habitToday(h.id) < h.effectiveTarget) {
      day = day.subtract(const Duration(days: 1));
    }
    for (var i = 0; i < 400; i++) {
      if (!h.appliesOn(day)) {
        day = day.subtract(const Duration(days: 1));
        continue;
      }
      final v = habitValue(h.id, dateKey(day));
      if (v >= h.effectiveTarget && h.effectiveTarget > 0) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int habitDaysMet(Habit h, int days) {
    var count = 0;
    for (var i = 0; i < days; i++) {
      final d = DateTime.now().subtract(Duration(days: i));
      if (!h.appliesOn(d)) continue;
      if (habitValue(h.id, dateKey(d)) >= h.effectiveTarget && h.effectiveTarget > 0) count++;
    }
    return count;
  }

  int habitDaysScheduled(Habit h, int days) {
    var count = 0;
    for (var i = 0; i < days; i++) {
      final d = DateTime.now().subtract(Duration(days: i));
      if (h.appliesOn(d)) count++;
    }
    return count;
  }

  // ------------------------------------------------------------------ study
  List<Topic> topicsOf(int subjectId) => topics.where((t) => t.subjectId == subjectId).toList();

  int get studyMinutesToday => studySessions
      .where((s) => s.date == todayKey)
      .fold(0, (sum, s) => sum + s.minutes);

  int get studyMinutesTotal => studySessions.fold(0, (sum, s) => sum + s.minutes);

  int get masteredTopics => topics.where((t) => t.level >= 5).length;

  int get revisionTopics => topics.where((t) => t.needsRevision).length;

  int get planDay {
    final start = DateTime.tryParse(planStart) ?? DateTime.now();
    final diff = DateTime.now().difference(DateTime(start.year, start.month, start.day)).inDays + 1;
    return diff.clamp(1, 30);
  }

  // ---------------------------------------------------------------- reading
  int get pagesToday => readingSessions
      .where((s) => s.date == todayKey)
      .fold(0, (sum, s) => sum + s.pages);

  Book? get currentBook {
    for (final b in books) {
      if (b.status == 'reading') return b;
    }
    return null;
  }

  // ------------------------------------------------------------------ quran
  QuranLog? get quranToday {
    for (final q in quranLogs) {
      if (q.date == todayKey) return q;
    }
    return null;
  }

  // --------------------------------------------------------------- lectures
  int get lectureMinutesToday =>
      lectureSessions.where((l) => l.date == todayKey).fold(0, (s, l) => s + l.minutes);

  int get lectureMinutesWeek {
    final from = dateKey(DateTime.now().subtract(const Duration(days: 6)));
    return lectureSessions
        .where((l) => l.date.compareTo(from) >= 0)
        .fold(0, (s, l) => s + l.minutes);
  }

  // -------------------------------------------------------------------- gym
  int get gymMinutesToday =>
      workoutSessions.where((w) => w.date == todayKey).fold(0, (s, w) => s + w.minutes);

  bool get isRestDay => !gymDays.contains(DateTime.now().weekday);

  // ------------------------------------------------------------------ sleep
  SleepLog? get sleepToday {
    for (final s in sleepLogs) {
      if (s.date == todayKey) return s;
    }
    return null;
  }

  DailyReview? get reviewToday {
    for (final r in reviews) {
      if (r.date == todayKey) return r;
    }
    return null;
  }

  /// Minutes actually recorded across every module today.
  int get actualMinutesToday {
    final act = todayLogs.values
        .where((l) => l.status == ActivityStatus.completed)
        .fold(0, (sum, l) => sum + (l.minutesDone > 0 ? l.minutesDone : 0));
    return act + lectureMinutesToday + gymMinutesToday + studyMinutesToday;
  }

  int get plannedMinutesToday => todayActivities.fold(0, (sum, a) => sum + a.durationMin);

  /// Planned minutes that were completed today.
  int get completedPlannedMinutes => todayActivities
      .where((a) => statusOf(a.id) == ActivityStatus.completed)
      .fold(0, (sum, a) => sum + a.durationMin);

  List<DateTime> lastNDays(int n) {
    final out = <DateTime>[];
    final now = DateTime.now();
    for (var i = n - 1; i >= 0; i--) {
      out.add(DateTime(now.year, now.month, now.day).subtract(Duration(days: i)));
    }
    return out;
  }
}

class AppStore extends AsyncNotifier<AppState> {
  Repository get repo => ref.read(repositoryProvider);

  @override
  Future<AppState> build() => _load();

  Future<AppState> _load() => loadAppState(repo);

  Future<void> reload() async {
    state = AsyncData(await _load());
  }

  /// Runs a write, then refreshes state so every screen sees it.
  Future<void> mutate(Future<void> Function(Repository repo) action) async {
    await action(repo);
    await reload();
  }

  // --------------------------------------------------------------- settings
  Future<void> setSetting(String key, String value) async {
    await repo.setSetting(key, value);
    await reload();
  }

  /// Saves the local profile (name + optional photo). Device-only.
  Future<void> saveProfile({required String name, String? photoName, bool clearPhoto = false}) async {
    final current = state.valueOrNull?.profile ?? Profile.empty;
    await repo.saveProfile(Profile(
      name: name.trim(),
      photoName: clearPhoto ? null : (photoName ?? current.photoName),
    ));
    if (clearPhoto) await ProfilePhoto.clear();
    await reload();
  }

  /// Wipes everything and seeds the defaults again (Settings → Start fresh).
  Future<void> startFresh() async {
    await ProfilePhoto.clear();
    await repo.resetToFactory();
    await reload();
  }

  Future<void> completeOnboarding({
    required String locale,
    required String theme,
    required int wakeMin,
    required int bedMin,
    required int studyTargetMin,
    required Set<int> gymDays,
    required Map<int, bool> habitEnabled,
    required bool notifications,
    String name = '',
    String? photoName,
    Set<String> modules = const {'quran', 'lecture', 'gym', 'study', 'reading', 'work', 'sleep'},
    bool startEmpty = false,
  }) async {
    await repo.setSetting('locale', locale);
    await repo.setSetting('theme', theme);
    await repo.setSetting('wake_min', wakeMin.toString());
    await repo.setSetting('bed_min', bedMin.toString());
    await repo.setSetting('study_target_min', studyTargetMin.toString());
    await repo.setSetting('gym_days', gymDays.join(','));
    await repo.setSetting('notifications', notifications ? '1' : '0');
    await repo.setSetting('plan_start', dateKey(DateTime.now()));
    await repo.saveProfile(Profile(name: name.trim(), photoName: photoName));
    await repo.applyModules(modules, startEmpty: startEmpty);
    if (locale == 'ar') {
      await repo.localizeSeedToArabic();
    }
    final habits = await repo.habits();
    for (final h in habits) {
      final on = habitEnabled[h.id] ?? true;
      await repo.updateHabit(h.copyWith(enabled: on));
    }
    await repo.setSetting('onboarded', '1');
    await reload();
  }

  Future<void> rerunOnboarding() async {
    await repo.setSetting('onboarded', '0');
    await reload();
  }

  // ------------------------------------------------------------- activities
  Future<void> saveActivity(Activity a) async {
    if (a.id > 0) {
      await repo.updateActivity(a);
    } else {
      await repo.insertActivity(a);
    }
    await reload();
  }

  Future<void> deleteActivity(int id) async {
    await repo.deleteActivity(id);
    await reload();
  }

  /// Records a session that was done away from the app.
  Future<void> logManualSession({
    required Activity activity,
    required int minutes,
    required DateTime at,
  }) async {
    await mutate((repo) => repo.logManualSession(activity: activity, minutes: minutes, at: at));
  }

  Future<void> setActivityStatus(Activity a, ActivityStatus status, {int? minutesDone}) async {
    final existing = state.valueOrNull?.todayLogs[a.id];
    await repo.upsertActivityLog(ActivityLog(
      id: existing?.id ?? 0,
      activityId: a.id,
      date: dateKey(DateTime.now()),
      status: status,
      minutesDone: minutesDone ?? existing?.minutesDone ?? (status == ActivityStatus.completed ? a.durationMin : 0),
      startedAt: status == ActivityStatus.inProgress ? DateTime.now().toIso8601String() : existing?.startedAt,
      endedAt: status == ActivityStatus.completed ? DateTime.now().toIso8601String() : null,
    ));
    await reload();
  }

  Future<void> shiftActivities(List<Activity> shifted) async {
    for (final a in shifted) {
      await repo.updateActivity(a);
    }
    await reload();
  }

  Future<void> reorderActivities(List<int> ids) async {
    await repo.reorderActivities(ids);
    await reload();
  }

  Future<void> clearTodayLogs() async {
    await repo.deleteActivityLogsFor(dateKey(DateTime.now()));
    await reload();
  }

  // ----------------------------------------------------------------- habits
  Future<void> setHabitValue(Habit h, double value) async {
    await repo.upsertHabitLog(h.id, dateKey(DateTime.now()), value);
    await reload();
  }

  Future<void> addHabitValue(Habit h, double delta) async {
    final current = state.valueOrNull?.habitToday(h.id) ?? 0;
    final next = (current + delta).clamp(0.0, 100000.0);
    await repo.upsertHabitLog(h.id, dateKey(DateTime.now()), next);
    await reload();
  }

  Future<void> createHabit(Habit h) async {
    await repo.createHabit(h);
    await reload();
  }

  Future<void> deleteHabit(Habit h) async {
    await repo.deleteHabit(h.id);
    await reload();
  }

  Future<void> updateHabit(Habit h) async {
    await repo.updateHabit(h);
    await reload();
  }

  Future<void> setHabitTargetOverride(Habit h, double? value) async {
    await repo.setHabitTargetOverride(h.id, value);
    await reload();
  }

  // ------------------------------------------------------------------ study
  Future<void> saveSubject(Subject s) async {
    if (s.id > 0) {
      await repo.updateSubject(s);
    } else {
      await repo.insertSubject(s);
    }
    await reload();
  }

  Future<void> deleteSubject(int id) async {
    await repo.deleteSubject(id);
    await reload();
  }

  Future<void> saveTopic(Topic t) async {
    if (t.id > 0) {
      await repo.updateTopic(t);
    } else {
      await repo.insertTopic(t);
    }
    await reload();
  }

  Future<void> setTopicLevel(Topic t, int level) async {
    await repo.updateTopic(t.copyWith(level: level, lastStudied: dateKey(DateTime.now())));
    await reload();
  }

  Future<void> deleteTopic(int id) async {
    await repo.deleteTopic(id);
    await reload();
  }

  Future<int> addStudySession(StudySession s) async {
    final id = await repo.insertStudySession(s);
    await reload();
    return id;
  }

  Future<void> finishStudySession(int id, {required int minutes, String? objectives, String? understood, String? explainable, String? exercises, String? weakPoints, String? questions, String? nextAction}) async {
    final existing = (state.valueOrNull?.studySessions ?? []).where((s) => s.id == id).firstOrNull;
    if (existing == null) return;
    await repo.updateStudySession(StudySession(
      id: existing.id,
      subjectId: existing.subjectId,
      topicId: existing.topicId,
      date: existing.date,
      minutes: minutes,
      objectives: objectives ?? existing.objectives,
      understood: understood ?? existing.understood,
      explainable: explainable ?? existing.explainable,
      exercises: exercises ?? existing.exercises,
      weakPoints: weakPoints ?? existing.weakPoints,
      questions: questions ?? existing.questions,
      nextAction: nextAction ?? existing.nextAction,
      startedAt: existing.startedAt,
      endedAt: DateTime.now().toIso8601String(),
    ));
    await reload();
  }

  // ------------------------------------------------------------------ books
  Future<void> saveBook(Book b) async {
    if (b.id > 0) {
      await repo.updateBook(b);
    } else {
      await repo.insertBook(b);
    }
    await reload();
  }

  Future<void> deleteBook(int id) async {
    await repo.deleteBook(id);
    await reload();
  }

  Future<void> logReading(Book b, int pages, int minutes) async {
    final newPage = (b.currentPage + pages).clamp(0, b.totalPages > 0 ? b.totalPages : 100000);
    final finished = b.totalPages > 0 && newPage >= b.totalPages;
    await repo.insertReadingSession(ReadingSession(
      id: 0,
      bookId: b.id,
      date: dateKey(DateTime.now()),
      pages: pages,
      minutes: minutes,
    ));
    await repo.updateBook(Book(
      id: b.id,
      title: b.title,
      author: b.author,
      totalPages: b.totalPages,
      currentPage: newPage,
      startDate: b.startDate,
      finishDate: finished ? dateKey(DateTime.now()) : b.finishDate,
      status: finished ? 'finished' : b.status,
      notes: b.notes,
    ));
    final habit = state.valueOrNull?.habits.where((h) => h.key == 'reading').firstOrNull;
    if (habit != null) {
      final current = state.valueOrNull?.habitToday(habit.id) ?? 0;
      await repo.upsertHabitLog(habit.id, dateKey(DateTime.now()), current + pages);
    }
    await reload();
  }

  // ------------------------------------------------------------------ quran
  Future<void> saveQuranLog(QuranLog log) async {
    await repo.upsertQuranLog(log);
    final habit = state.valueOrNull?.habits.where((h) => h.key == 'quran').firstOrNull;
    if (habit != null) {
      await repo.upsertHabitLog(habit.id, log.date, log.juz);
    }
    await reload();
  }

  // --------------------------------------------------------------- lectures
  Future<int> startLecture(String title) async {
    final id = await repo.insertLectureSession({
      'date': dateKey(DateTime.now()),
      'title': title,
      'minutes': 0,
      'started_at': DateTime.now().toIso8601String(),
    });
    await reload();
    return id;
  }

  Future<void> finishLecture(int id, int minutes) async {
    await repo.updateLectureSession(id, {
      'minutes': minutes,
      'ended_at': DateTime.now().toIso8601String(),
    });
    await _bumpHabit('lecture', minutes);
    await reload();
  }

  Future<void> addLectureMinutes(String title, int minutes) async {
    await repo.insertLectureSession({
      'date': dateKey(DateTime.now()),
      'title': title,
      'minutes': minutes,
      'started_at': DateTime.now().toIso8601String(),
      'ended_at': DateTime.now().toIso8601String(),
    });
    await _bumpHabit('lecture', minutes);
    await reload();
  }

  Future<void> deleteLecture(int id) async {
    await repo.deleteLectureSession(id);
    await reload();
  }

  // -------------------------------------------------------------------- gym
  Future<int> startWorkout(String type) async {
    final id = await repo.insertWorkoutSession({
      'date': dateKey(DateTime.now()),
      'type': type,
      'minutes': 0,
      'started_at': DateTime.now().toIso8601String(),
    });
    await reload();
    return id;
  }

  Future<void> finishWorkout(int id, int minutes, {String? note}) async {
    await repo.updateWorkoutSession(id, {
      'minutes': minutes,
      'ended_at': DateTime.now().toIso8601String(),
      if (note != null) 'note': note,
    });
    await _bumpHabit('gym', minutes);
    await reload();
  }

  Future<void> deleteWorkout(int id) async {
    await repo.deleteWorkoutSession(id);
    await reload();
  }

  Future<void> logSleep(int bedMin, int wakeMin) async {
    await repo.upsertSleepLog(SleepLog(id: 0, date: dateKey(DateTime.now()), bedMin: bedMin, wakeMin: wakeMin));
    await reload();
  }

  Future<void> saveReview(DailyReview r) async {
    await repo.upsertReview(r);
    await reload();
  }

  // ------------------------------------------------------------------ tasks
  Future<void> saveTask(Task t) async {
    if (t.id > 0) {
      await repo.updateTask(t);
    } else {
      await repo.insertTask(t);
    }
    await reload();
  }

  Future<void> toggleTask(Task t) async {
    if (t.done) {
      await repo.deleteTask(t.id);
    } else {
      await repo.updateTask(Task(
        id: t.id,
        title: t.title,
        note: t.note,
        dueDate: t.dueDate,
        done: true,
        createdDate: t.createdDate,
      ));
    }
    await reload();
  }

  Future<void> deleteTask(int id) async {
    await repo.deleteTask(id);
    await reload();
  }

  // -------------------------------------------------------------- reminders
  Future<void> updateReminder(Reminder r) async {
    await repo.updateReminder(r);
    await reload();
  }

  Future<void> _bumpHabit(String key, int amount) async {
    final habit = state.valueOrNull?.habits.where((h) => h.key == key).firstOrNull;
    if (habit == null) return;
    final current = state.valueOrNull?.habitToday(habit.id) ?? 0;
    await repo.upsertHabitLog(habit.id, dateKey(DateTime.now()), current + amount);
  }
}


/// Loads the whole app state from a repository. Shared by the store and by
/// tests that render a real first run.
Future<AppState> loadAppState(Repository repo) async {
    final now = DateTime.now();
    final from = dateKey(now.subtract(const Duration(days: 120)));
    final to = dateKey(now.add(const Duration(days: 1)));
    final results = await Future.wait([
      repo.settings(),
      repo.categories(),
      repo.activities(),
      repo.activityLogsFor(dateKey(now)),
      repo.activityLogsBetween(from, to),
      repo.habits(),
      repo.habitLogsBetween(from, to),
      repo.subjects(),
      repo.topics(),
      repo.studySessionsBetween(from, to),
      repo.books(),
      repo.readingSessionsBetween(from, to),
      repo.quranLogsBetween(from, to),
      repo.lectureSessionsBetween(from, to),
      repo.workoutSessionsBetween(from, to),
      repo.sleepLogsBetween(from, to),
      repo.reviewsBetween(from, to),
      repo.tasks(),
      repo.reminders(),
      repo.profile(),
    ]);
    final rawProfile = results[19] as Profile;
    final profile = rawProfile.copyWith(photoPath: await ProfilePhoto.pathFor(rawProfile.photoName));
    return AppState(
      settings: results[0] as Map<String, String>,
      categories: results[1] as List<CategoryDef>,
      activities: results[2] as List<Activity>,
      todayLogs: results[3] as Map<int, ActivityLog>,
      activityLogHistory: results[4] as List<ActivityLog>,
      habits: results[5] as List<Habit>,
      habitLogs: results[6] as List<HabitLog>,
      subjects: results[7] as List<Subject>,
      topics: results[8] as List<Topic>,
      studySessions: results[9] as List<StudySession>,
      books: results[10] as List<Book>,
      readingSessions: results[11] as List<ReadingSession>,
      quranLogs: results[12] as List<QuranLog>,
      lectureSessions: results[13] as List<LectureSession>,
      workoutSessions: results[14] as List<WorkoutSession>,
      sleepLogs: results[15] as List<SleepLog>,
      reviews: results[16] as List<DailyReview>,
      tasks: results[17] as List<Task>,
      reminders: results[18] as List<Reminder>,
      profile: profile,
    );
}
