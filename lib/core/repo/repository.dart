import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../models/models.dart';

/// Thin data-access layer over SQLite. One place for every query.
class Repository {
  Repository(this._app);

  final AppDatabase _app;
  Database get _db => _app.db;

  // ---------------------------------------------------------------- settings
  Future<Map<String, String>> settings() async {
    final rows = await _db.query('settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  Future<void> setSetting(String key, String value) async {
    await _db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }


  // ----------------------------------------------------------------- profile
  Future<Profile> profile() async {
    final rows = await _db.query('profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return Profile.empty;
    return Profile.fromMap(rows.first);
  }

  Future<void> saveProfile(Profile p) async {
    await _db.insert('profile', p.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ----------------------------------------------------------------- modules
  /// Categories a "module" owns. Turning a module off removes its activities
  /// (with their logs and reminders) so someone who never goes to the gym never
  /// sees a gym block.
  static const Map<String, List<String>> moduleCategories = {
    'quran': ['quran'],
    'lecture': ['lecture'],
    'gym': ['gym'],
    'study': ['study'],
    'reading': ['reading'],
    'work': ['work'],
    'sleep': ['sleep'],
  };

  static const Map<String, List<String>> moduleHabits = {
    'quran': ['quran'],
    'lecture': ['lecture'],
    'gym': ['gym'],
    'study': ['study'],
    'reading': ['reading'],
  };

  /// Applies onboarding choices to the freshly seeded day.
  /// [startEmpty] keeps only the bare minimum: waking up and the daily review.
  Future<void> applyModules(Set<String> enabled, {bool startEmpty = false}) async {
    final drop = <String>{};
    for (final e in moduleCategories.entries) {
      if (startEmpty || !enabled.contains(e.key)) drop.addAll(e.value);
    }
    if (startEmpty) drop.add('break');
    if (drop.isNotEmpty) {
      final marks = List.filled(drop.length, '?').join(',');
      final args = drop.toList();
      await _db.rawDelete(
          'DELETE FROM activity_logs WHERE activity_id IN (SELECT id FROM activities WHERE category IN ($marks))', args);
      await _db.rawDelete(
          'DELETE FROM reminders WHERE ref_id IN (SELECT id FROM activities WHERE category IN ($marks))', args);
      await _db.delete('activities', where: 'category IN ($marks)', whereArgs: args);
    }
    if (startEmpty) {
      await _db.delete('activities', where: "title NOT IN ('Wake up', 'Daily review')");
      await _db.delete('reminders', where: "kind = 'activity'");
      await _db.update('habits', {'enabled': 0});
      await _db.delete('topics');
      await _db.delete('subjects');
    } else {
      if (!enabled.contains('study')) await _db.delete('reminders', where: "kind = 'study'");
      if (!enabled.contains('sleep')) await _db.delete('reminders', where: "kind = 'sleep'");
      final habits = await _db.query('habits');
      for (final h in habits) {
        final key = h['key'] as String;
        String? owner;
        for (final e in moduleHabits.entries) {
          if (e.value.contains(key)) owner = e.key;
        }
        if (owner != null && !enabled.contains(owner)) {
          await _db.update('habits', {'enabled': 0}, where: 'id = ?', whereArgs: [h['id']]);
        }
      }
    }
  }

  // ------------------------------------------------------------ factory reset
  /// Wipes every table and re-seeds the defaults, so a new person on a new
  /// phone begins clean.
  Future<void> resetToFactory() async {
    await _db.execute('PRAGMA foreign_keys = OFF');
    for (final t in [
      'activity_logs', 'habit_logs', 'study_sessions', 'reading_sessions', 'quran_logs',
      'lecture_sessions', 'workout_sessions', 'sleep_logs', 'daily_reviews', 'tasks',
      'reminders', 'topics', 'subjects', 'books', 'habits', 'activities', 'categories',
      'settings', 'profile',
    ]) {
      await _db.delete(t);
    }
    await _db.execute('PRAGMA foreign_keys = ON');
    await AppDatabase.seedDatabase(_db);
  }

  // -------------------------------------------------------------- categories
  Future<List<CategoryDef>> categories() async {
    final rows = await _db.query('categories', orderBy: 'id');
    return rows.map(CategoryDef.fromMap).toList();
  }

  Future<int> addCategory(CategoryDef c) => _db.insert('categories', c.toMap());
  Future<void> deleteCategory(int id) => _db.delete('categories', where: 'id = ?', whereArgs: [id]);

  // -------------------------------------------------------------- activities
  Future<List<Activity>> activities() async {
    final rows = await _db.query('activities', orderBy: 'sort_order, start_min');
    return rows.map(Activity.fromMap).toList();
  }

  Future<int> insertActivity(Activity a) async {
    final maxOrder = Sqflite.firstIntValue(
          await _db.rawQuery('SELECT MAX(sort_order) FROM activities'),
        ) ??
        0;
    return _db.insert('activities', a.copyWith(sortOrder: maxOrder + 1).toMap());
  }

  Future<void> updateActivity(Activity a) =>
      _db.update('activities', a.toMap(), where: 'id = ?', whereArgs: [a.id]);

  Future<void> deleteActivity(int id) async {
    await _db.delete('activity_logs', where: 'activity_id = ?', whereArgs: [id]);
    await _db.delete('activities', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> reorderActivities(List<int> orderedIds) async {
    final batch = _db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update('activities', {'sort_order': i}, where: 'id = ?', whereArgs: [orderedIds[i]]);
    }
    await batch.commit(noResult: true);
  }

  // ----------------------------------------------------------- activity logs
  Future<Map<int, ActivityLog>> activityLogsFor(String date) async {
    final rows = await _db.query('activity_logs', where: 'date = ?', whereArgs: [date]);
    return {
      for (final r in rows) (r['activity_id'] as int): ActivityLog.fromMap(r),
    };
  }

  Future<List<ActivityLog>> activityLogsBetween(String from, String to) async {
    final rows = await _db.query('activity_logs',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date');
    return rows.map(ActivityLog.fromMap).toList();
  }

  Future<void> upsertActivityLog(ActivityLog log) async {
    await _db.insert(
      'activity_logs',
      {
        'activity_id': log.activityId,
        'date': log.date,
        'status': statusToDb(log.status),
        'minutes_done': log.minutesDone,
        'started_at': log.startedAt,
        'ended_at': log.endedAt,
        'notes': log.notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteActivityLogsFor(String date) =>
      _db.delete('activity_logs', where: 'date = ?', whereArgs: [date]);

  /// A session that happened without the app running. It is written the same
  /// way a timed session is: the day's block gets the minutes, and the module
  /// that owns the block gets its own record, so the totals agree. Minutes are
  /// added to whatever the block already has, never replacing it.
  Future<void> logManualSession({
    required Activity activity,
    required int minutes,
    required DateTime at,
  }) async {
    final date = dateKey(at);
    final existing = await activityLogsFor(date);
    final log = existing[activity.id];
    final endedAt = at.add(Duration(minutes: minutes));
    await upsertActivityLog(ActivityLog(
      id: log?.id ?? 0,
      activityId: activity.id,
      date: date,
      status: ActivityStatus.completed,
      minutesDone: (log?.minutesDone ?? 0) + minutes,
      startedAt: at.toIso8601String(),
      endedAt: endedAt.toIso8601String(),
      notes: [if (log != null && log.notes.isNotEmpty) log.notes, 'manual'].join(' '),
    ));

    final started = at.toIso8601String();
    final ended = endedAt.toIso8601String();
    switch (activity.category) {
      case 'study':
        await insertStudySession(StudySession(
          id: 0,
          date: date,
          minutes: minutes,
          startedAt: started,
          endedAt: ended,
        ));
      case 'lecture':
        await insertLectureSession({
          'date': date,
          'title': activity.title,
          'minutes': minutes,
          'started_at': started,
          'ended_at': ended,
          'note': 'manual',
        });
      case 'gym':
        await insertWorkoutSession({
          'date': date,
          'type': activity.title,
          'minutes': minutes,
          'started_at': started,
          'ended_at': ended,
          'note': 'manual',
        });
      case 'reading':
        final shelf = await books();
        if (shelf.isNotEmpty) {
          await insertReadingSession(ReadingSession(
            id: 0,
            bookId: shelf.first.id,
            date: date,
            minutes: minutes,
            note: 'manual',
          ));
        }
    }
  }

  // ------------------------------------------------------------------ habits
  Future<List<Habit>> habits() async {
    final rows = await _db.query('habits', orderBy: 'id');
    return rows.map((r) {
      final h = Habit.fromMap(r);
      final overrideDate = r['today_target_date'] as String?;
      final override = (r['today_target'] as num?)?.toDouble();
      if (overrideDate != null && override != null && overrideDate == dateKey(DateTime.now())) {
        return h.copyWith(todayTarget: override);
      }
      return h;
    }).toList();
  }

  /// Adds a habit the person wrote themselves. Returns the new row id.
  Future<int> createHabit(Habit h) async {
    final map = h.toMap()..remove('id');
    return _db.insert('habits', map);
  }

  /// Removes a habit and its history. Seeded habits are not deleted from the
  /// UI, but the data path is the same.
  Future<void> deleteHabit(int id) async {
    await _db.delete('habit_logs', where: 'habit_id = ?', whereArgs: [id]);
    await _db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateHabit(Habit h) async {
    final map = h.toMap();
    await _db.update('habits', map, where: 'id = ?', whereArgs: [h.id]);
  }

  Future<void> setHabitTargetOverride(int habitId, double? value) async {
    await _db.update(
      'habits',
      {
        'today_target': value,
        'today_target_date': value == null ? null : dateKey(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<List<HabitLog>> habitLogsBetween(String from, String to) async {
    final rows = await _db.query('habit_logs',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date');
    return rows.map(HabitLog.fromMap).toList();
  }

  Future<void> upsertHabitLog(int habitId, String date, double value) async {
    await _db.insert(
      'habit_logs',
      {'habit_id': habitId, 'date': date, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ------------------------------------------------------------------- focus
  Future<int> logFocusSession({
    required int activityId,
    required int minutes,
    required bool completed,
    String? startedAt,
  }) async {
    return _db.insert('focus_sessions', {
      'activity_id': activityId,
      'date': dateKey(DateTime.now()),
      'minutes': minutes,
      'started_at': startedAt ?? DateTime.now().toIso8601String(),
      'completed': completed ? 1 : 0,
    });
  }

  Future<List<FocusSession>> focusSessionsBetween(String from, String to) async {
    final rows = await _db.query('focus_sessions',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'id');
    return rows.map(FocusSession.fromMap).toList();
  }

  /// Every focus session ever logged, oldest first. The stats screen needs the
  /// whole set to report all-time totals and the best record.
  Future<List<FocusSession>> allFocusSessions() async {
    final rows = await _db.query('focus_sessions', orderBy: 'id');
    return rows.map(FocusSession.fromMap).toList();
  }

  Future<List<FocusSession>> focusSessionsFor(String date) async {
    final rows = await _db.query('focus_sessions',
        where: 'date = ?', whereArgs: [date], orderBy: 'id DESC');
    return rows.map(FocusSession.fromMap).toList();
  }

  // ---------------------------------------------------------------- subjects
  Future<List<Subject>> subjects() async {
    final rows = await _db.query('subjects', where: 'archived = 0', orderBy: 'sort_order, id');
    return rows.map(Subject.fromMap).toList();
  }

  Future<int> insertSubject(Subject s) => _db.insert('subjects', s.toMap());
  Future<void> updateSubject(Subject s) =>
      _db.update('subjects', s.toMap(), where: 'id = ?', whereArgs: [s.id]);
  Future<void> deleteSubject(int id) async {
    await _db.delete('topics', where: 'subject_id = ?', whereArgs: [id]);
    await _db.delete('subjects', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Topic>> topics() async {
    final rows = await _db.query('topics', orderBy: 'subject_id, id');
    return rows.map(Topic.fromMap).toList();
  }

  Future<int> insertTopic(Topic t) => _db.insert('topics', t.toMap());
  Future<void> updateTopic(Topic t) =>
      _db.update('topics', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  Future<void> deleteTopic(int id) => _db.delete('topics', where: 'id = ?', whereArgs: [id]);

  Future<int> insertStudySession(StudySession s) => _db.insert('study_sessions', s.toMap());
  Future<void> updateStudySession(StudySession s) =>
      _db.update('study_sessions', s.toMap(), where: 'id = ?', whereArgs: [s.id]);
  Future<void> deleteStudySession(int id) =>
      _db.delete('study_sessions', where: 'id = ?', whereArgs: [id]);

  Future<List<StudySession>> studySessionsBetween(String from, String to) async {
    final rows = await _db.query('study_sessions',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC, id DESC');
    return rows.map(StudySession.fromMap).toList();
  }

  Future<List<StudySession>> openStudySessions() async {
    final rows = await _db.query('study_sessions',
        where: 'started_at IS NOT NULL AND ended_at IS NULL', orderBy: 'id DESC');
    return rows.map(StudySession.fromMap).toList();
  }

  // ------------------------------------------------------------------- books
  Future<List<Book>> books() async {
    final rows = await _db.query('books', orderBy: "CASE WHEN status='reading' THEN 0 ELSE 1 END, id DESC");
    return rows.map(Book.fromMap).toList();
  }

  Future<int> insertBook(Book b) => _db.insert('books', b.toMap());
  Future<void> updateBook(Book b) =>
      _db.update('books', b.toMap(), where: 'id = ?', whereArgs: [b.id]);
  Future<void> deleteBook(int id) async {
    await _db.delete('reading_sessions', where: 'book_id = ?', whereArgs: [id]);
    await _db.delete('books', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ReadingSession>> readingSessionsBetween(String from, String to) async {
    final rows = await _db.query('reading_sessions',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC');
    return rows.map(ReadingSession.fromMap).toList();
  }

  Future<int> insertReadingSession(ReadingSession s) => _db.insert('reading_sessions', {
        'book_id': s.bookId,
        'date': s.date,
        'pages': s.pages,
        'minutes': s.minutes,
        'note': s.note,
      });

  // ------------------------------------------------------------------- quran
  Future<List<QuranLog>> quranLogsBetween(String from, String to) async {
    final rows = await _db.query('quran_logs',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC');
    return rows.map(QuranLog.fromMap).toList();
  }

  Future<void> upsertQuranLog(QuranLog log) async {
    await _db.insert(
      'quran_logs',
      {
        'date': log.date,
        'juz': log.juz,
        'completed': log.completed ? 1 : 0,
        'start_time': log.startTime,
        'end_time': log.endTime,
        'notes': log.notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------- lectures
  Future<List<LectureSession>> lectureSessionsBetween(String from, String to) async {
    final rows = await _db.query('lecture_sessions',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC, id DESC');
    return rows.map(LectureSession.fromMap).toList();
  }

  Future<int> insertLectureSession(Map<String, Object?> values) =>
      _db.insert('lecture_sessions', values);

  Future<void> updateLectureSession(int id, Map<String, Object?> values) =>
      _db.update('lecture_sessions', values, where: 'id = ?', whereArgs: [id]);

  Future<void> deleteLectureSession(int id) =>
      _db.delete('lecture_sessions', where: 'id = ?', whereArgs: [id]);

  // -------------------------------------------------------------------- gym
  Future<List<WorkoutSession>> workoutSessionsBetween(String from, String to) async {
    final rows = await _db.query('workout_sessions',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC, id DESC');
    return rows.map(WorkoutSession.fromMap).toList();
  }

  Future<int> insertWorkoutSession(Map<String, Object?> values) =>
      _db.insert('workout_sessions', values);

  Future<void> updateWorkoutSession(int id, Map<String, Object?> values) =>
      _db.update('workout_sessions', values, where: 'id = ?', whereArgs: [id]);

  Future<void> deleteWorkoutSession(int id) =>
      _db.delete('workout_sessions', where: 'id = ?', whereArgs: [id]);

  // ------------------------------------------------------------------ sleep
  Future<List<SleepLog>> sleepLogsBetween(String from, String to) async {
    final rows = await _db.query('sleep_logs',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC');
    return rows.map(SleepLog.fromMap).toList();
  }

  Future<void> upsertSleepLog(SleepLog log) async {
    await _db.insert(
      'sleep_logs',
      {'date': log.date, 'bed_min': log.bedMin, 'wake_min': log.wakeMin, 'note': log.note},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ----------------------------------------------------------------- review
  Future<List<DailyReview>> reviewsBetween(String from, String to) async {
    final rows = await _db.query('daily_reviews',
        where: 'date >= ? AND date <= ?', whereArgs: [from, to], orderBy: 'date DESC');
    return rows.map(DailyReview.fromMap).toList();
  }

  Future<void> upsertReview(DailyReview r) async {
    await _db.insert('daily_reviews', r.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ------------------------------------------------------------------ tasks
  Future<List<Task>> tasks() async {
    final rows = await _db.query('tasks', where: 'done = 0', orderBy: 'due_date, id DESC');
    return rows.map(Task.fromMap).toList();
  }

  Future<int> insertTask(Task t) => _db.insert('tasks', t.toMap());
  Future<void> updateTask(Task t) =>
      _db.update('tasks', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  Future<void> deleteTask(int id) => _db.delete('tasks', where: 'id = ?', whereArgs: [id]);

  // -------------------------------------------------------------- reminders
  Future<List<Reminder>> reminders() async {
    final rows = await _db.query('reminders', orderBy: 'time_min');
    return rows.map(Reminder.fromMap).toList();
  }

  Future<void> updateReminder(Reminder r) =>
      _db.update('reminders', r.toMap(), where: 'id = ?', whereArgs: [r.id]);

  Future<int> insertReminder(Reminder r) => _db.insert('reminders', r.toMap());
  Future<void> deleteReminder(int id) => _db.delete('reminders', where: 'id = ?', whereArgs: [id]);

  /// Rewrites the seeded day and reminders into Arabic when someone onboards in Arabic.
  /// Only the untouched seed titles are matched, so user edits are never overwritten.
  Future<void> localizeSeedToArabic() async {
    const titles = {
      'Wake up': 'الاستيقاظ',
      'Quran — 1 Juz': 'القرآن — جزء واحد',
      'Gym session': 'حصة الجيم',
      'Breakfast': 'الإفطار',
      'Deep study — C# / .NET': 'دراسة عميقة — دوت نت',
      'Short break': 'راحة قصيرة',
      'Deep study — second block': 'دراسة عميقة — الجلسة الثانية',
      'Lunch & rest': 'الغداء والراحة',
      'Focused work or study': 'عمل أو دراسة مركّزة',
      'Second work block': 'جلسة عمل ثانية',
      'Work or study': 'عمل أو دراسة',
      'WorkFlow project': 'مشروع وورك فلو',
      'Personal tasks': 'مهام شخصية',
      'Reading': 'القراءة',
      'Break': 'راحة',
      'Religious lecture': 'محاضرة دينية',
      'Study revision': 'مراجعة الدراسة',
      'Dinner & family': 'العشاء والعائلة',
      'Evening reading': 'قراءة مسائية',
      'Daily review': 'المراجعة اليومية',
      'Wind down': 'الاسترخاء',
      'Sleep': 'النوم',
    };
    const descriptions = {
      'Wake up': 'الفجر، ماء، وبداية هادئة.',
      'Quran — 1 Juz': 'اقرأ جزءاً كاملاً.',
      'Gym session': 'تمرين قوة أو كارديو.',
      'Breakfast': 'إفطار على مهل بدون شاشات.',
      'Deep study — C# / .NET': 'جلسة تركيز: موضوع واحد بدون تشتيت.',
      'Short break': 'قف، تمدد، اشرب ماء.',
      'Deep study — second block': 'جلسة تركيز ثانية أو تمارين عملية.',
      'Lunch & rest': 'كل، امشِ، وجدّد طاقتك.',
      'WorkFlow project': 'بناء نظام إدارة الأعمال.',
      'Personal tasks': 'مشاوير وأعمال إدارية.',
      'Reading': 'اقرأ كتابك الحالي.',
      'Break': 'شاي، حركة، هواء نقي.',
      'Religious lecture': 'استمع ودوّن الملاحظات.',
      'Study revision': 'راجع نقاط الضعف من اليوم.',
      'Dinner & family': 'ابتعد عن العمل.',
      'Evening reading': 'قراءة خفيفة قبل النوم.',
      'Daily review': 'أنهِ يومك في دقيقتين.',
      'Wind down': 'بدون شاشات. استعد للغد.',
      'Sleep': 'وقت النوم المستهدف.',
      'Read a page or two, whatever you can.': 'اقرأ صفحة أو صفحتين، ما تستطيعه.',
      'One small topic, done properly.': 'موضوع صغير واحد، بإتقان.',
      'A few pages.': 'بضع صفحات.',
      'Two minutes, then close.': 'دقيقتان ثم أنهِ يومك.',
    };
    const reminderTitles = {
      'Wake up': 'الاستيقاظ',
      'Quran — 1 Juz': 'القرآن — جزء واحد',
      'Gym session': 'حصة الجيم',
      'Deep study': 'دراسة عميقة',
      'Religious lecture': 'محاضرة دينية',
      'Evening revision': 'مراجعة مسائية',
      'Wind down for sleep': 'الاسترخاء قبل النوم',
    };
    final batch = _db.batch();
    titles.forEach((en, ar) {
      batch.update('activities', {'title': ar, 'description': descriptions[en] ?? ''},
          where: 'title = ?', whereArgs: [en]);
    });
    reminderTitles.forEach((en, ar) {
      batch.update('reminders', {'title': ar}, where: 'title = ?', whereArgs: [en]);
    });
    await batch.commit(noResult: true);
  }

  // ------------------------------------------------------- backup / restore
  static const exportTables = [
    'settings', 'categories', 'activities', 'activity_logs', 'habits', 'habit_logs', 'focus_sessions',
    'subjects', 'topics', 'study_sessions', 'books', 'reading_sessions', 'quran_logs',
    'lecture_sessions', 'workout_sessions', 'sleep_logs', 'daily_reviews', 'tasks', 'reminders',
    'profile',
  ];

  Future<Map<String, Object?>> exportAll() async {
    final data = <String, Object?>{};
    for (final t in exportTables) {
      data[t] = await _db.query(t);
    }
    return {
      'app': 'DAYFLOW',
      'schema': AppDatabase.schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': data,
    };
  }

  Future<String> exportJson() async => const JsonEncoder.withIndent('  ').convert(await exportAll());

  /// Validates then replaces all data. Throws [FormatException] on an invalid file.
  Future<void> importJson(String raw) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const FormatException('not_json');
    }
    if (decoded is! Map<String, Object?>) throw const FormatException('not_dayflow');
    if (decoded['app'] != 'DAYFLOW') throw const FormatException('not_dayflow');
    final tables = decoded['tables'];
    if (tables is! Map<String, Object?>) throw const FormatException('no_tables');
    for (final t in exportTables) {
      final rows = tables[t];
      if (rows == null) continue;
      if (rows is! List) throw FormatException('bad_table_$t');
      for (final r in rows) {
        if (r is! Map) throw FormatException('bad_row_$t');
      }
    }
    final version = decoded['schema'];
    if (version is int && version > AppDatabase.schemaVersion) {
      throw const FormatException('newer_schema');
    }

    await _db.transaction((txn) async {
      for (final t in exportTables.reversed) {
        await txn.delete(t);
      }
      for (final t in exportTables) {
        final rows = tables[t] as List?;
        if (rows == null) continue;
        for (final r in rows) {
          await txn.insert(t, Map<String, Object?>.from(r as Map));
        }
      }
    });
  }
}
