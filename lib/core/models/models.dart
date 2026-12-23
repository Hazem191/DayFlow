/// Plain data models for DAYFLOW. All persistence uses these maps.
library;

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String timeLabel(int minutes, {bool arabic = false}) {
  final m = ((minutes % 1440) + 1440) % 1440;
  final h24 = m ~/ 60;
  final mm = m % 60;
  if (arabic) {
    final period = h24 < 12 ? 'ص' : 'م';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${mm.toString().padLeft(2, '0')} $period';
  }
  final period = h24 < 12 ? 'AM' : 'PM';
  final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
  return '$h12:${mm.toString().padLeft(2, '0')} $period';
}

int nowMinutes() {
  final n = DateTime.now();
  return n.hour * 60 + n.minute;
}

enum ActivityStatus { notStarted, inProgress, completed, skipped, rescheduled }

ActivityStatus statusFromDb(String? v) {
  switch (v) {
    case 'in_progress':
      return ActivityStatus.inProgress;
    case 'completed':
      return ActivityStatus.completed;
    case 'skipped':
      return ActivityStatus.skipped;
    case 'rescheduled':
      return ActivityStatus.rescheduled;
    default:
      return ActivityStatus.notStarted;
  }
}

String statusToDb(ActivityStatus s) => switch (s) {
      ActivityStatus.notStarted => 'not_started',
      ActivityStatus.inProgress => 'in_progress',
      ActivityStatus.completed => 'completed',
      ActivityStatus.skipped => 'skipped',
      ActivityStatus.rescheduled => 'rescheduled',
    };

enum Recurrence { daily, weekdays, weekends, once }

Recurrence recurrenceFromDb(String? v) => switch (v) {
      'weekdays' => Recurrence.weekdays,
      'weekends' => Recurrence.weekends,
      'once' => Recurrence.once,
      _ => Recurrence.daily,
    };

String recurrenceToDb(Recurrence r) => r.name;

bool recurrenceMatches(Recurrence r, DateTime day, String? createdDate) {
  switch (r) {
    case Recurrence.daily:
      return true;
    case Recurrence.weekdays:
      return day.weekday <= 5;
    case Recurrence.weekends:
      return day.weekday >= 6;
    case Recurrence.once:
      return createdDate == null || createdDate == dateKey(day);
  }
}

class CategoryDef {
  CategoryDef({
    required this.id,
    required this.key,
    required this.nameEn,
    required this.nameAr,
    required this.color,
    required this.icon,
  });

  final int id;
  final String key;
  final String nameEn;
  final String nameAr;
  final int color;
  final String icon;

  String label(bool ar) => ar ? nameAr : nameEn;

  factory CategoryDef.fromMap(Map<String, Object?> m) => CategoryDef(
        id: m['id'] as int,
        key: m['key'] as String,
        nameEn: m['name_en'] as String,
        nameAr: m['name_ar'] as String,
        color: (m['color'] as int?) ?? 0xFF8B7CF6,
        icon: (m['icon'] as String?) ?? 'spark',
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'key': key,
        'name_en': nameEn,
        'name_ar': nameAr,
        'color': color,
        'icon': icon,
      };
}

class Activity {
  Activity({
    required this.id,
    required this.title,
    this.description = '',
    required this.category,
    required this.startMin,
    required this.durationMin,
    this.recurrence = Recurrence.daily,
    this.priority = 1,
    this.reminderMin,
    this.enabled = true,
    this.isFixed = false,
    this.notes = '',
    required this.createdDate,
    this.sortOrder = 0,
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final int startMin;
  final int durationMin;
  final Recurrence recurrence;
  final int priority;
  final int? reminderMin;
  final bool enabled;
  final bool isFixed;
  final String notes;
  final String createdDate;
  final int sortOrder;

  int get endMin => startMin + durationMin;

  Activity copyWith({
    int? id,
    String? title,
    String? description,
    String? category,
    int? startMin,
    int? durationMin,
    Recurrence? recurrence,
    int? priority,
    int? reminderMin,
    bool clearReminder = false,
    bool? enabled,
    bool? isFixed,
    String? notes,
    String? createdDate,
    int? sortOrder,
  }) =>
      Activity(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        startMin: startMin ?? this.startMin,
        durationMin: durationMin ?? this.durationMin,
        recurrence: recurrence ?? this.recurrence,
        priority: priority ?? this.priority,
        reminderMin: clearReminder ? null : (reminderMin ?? this.reminderMin),
        enabled: enabled ?? this.enabled,
        isFixed: isFixed ?? this.isFixed,
        notes: notes ?? this.notes,
        createdDate: createdDate ?? this.createdDate,
        sortOrder: sortOrder ?? this.sortOrder,
      );

  factory Activity.fromMap(Map<String, Object?> m) => Activity(
        id: m['id'] as int,
        title: m['title'] as String,
        description: (m['description'] as String?) ?? '',
        category: (m['category'] as String?) ?? 'personal',
        startMin: (m['start_min'] as int?) ?? 0,
        durationMin: (m['duration_min'] as int?) ?? 30,
        recurrence: recurrenceFromDb(m['recurrence'] as String?),
        priority: (m['priority'] as int?) ?? 1,
        reminderMin: m['reminder_min'] as int?,
        enabled: ((m['enabled'] as int?) ?? 1) == 1,
        isFixed: ((m['is_fixed'] as int?) ?? 0) == 1,
        notes: (m['notes'] as String?) ?? '',
        createdDate: (m['created_date'] as String?) ?? '',
        sortOrder: (m['sort_order'] as int?) ?? 0,
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'title': title,
        'description': description,
        'category': category,
        'start_min': startMin,
        'duration_min': durationMin,
        'recurrence': recurrenceToDb(recurrence),
        'priority': priority,
        'reminder_min': reminderMin,
        'enabled': enabled ? 1 : 0,
        'is_fixed': isFixed ? 1 : 0,
        'notes': notes,
        'created_date': createdDate,
        'sort_order': sortOrder,
      };
}

class ActivityLog {
  ActivityLog({
    required this.id,
    required this.activityId,
    required this.date,
    required this.status,
    this.minutesDone = 0,
    this.startedAt,
    this.endedAt,
    this.notes = '',
  });

  final int id;
  final int activityId;
  final String date;
  final ActivityStatus status;
  final int minutesDone;
  final String? startedAt;
  final String? endedAt;
  final String notes;

  factory ActivityLog.fromMap(Map<String, Object?> m) => ActivityLog(
        id: m['id'] as int,
        activityId: m['activity_id'] as int,
        date: m['date'] as String,
        status: statusFromDb(m['status'] as String?),
        minutesDone: (m['minutes_done'] as int?) ?? 0,
        startedAt: m['started_at'] as String?,
        endedAt: m['ended_at'] as String?,
        notes: (m['notes'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'activity_id': activityId,
        'date': date,
        'status': statusToDb(status),
        'minutes_done': minutesDone,
        'started_at': startedAt,
        'ended_at': endedAt,
        'notes': notes,
      };
}

enum HabitType { duration, quantity, completion }

HabitType habitTypeFromDb(String? v) => switch (v) {
      'quantity' => HabitType.quantity,
      'completion' => HabitType.completion,
      _ => HabitType.duration,
    };

class Habit {
  Habit({
    required this.id,
    required this.key,
    required this.nameEn,
    required this.nameAr,
    required this.type,
    required this.target,
    required this.unitEn,
    required this.unitAr,
    required this.icon,
    required this.color,
    this.enabled = true,
    this.paused = false,
    this.weekdays = '1,2,3,4,5,6,7',
    this.todayTarget,
  });

  final int id;
  final String key;
  final String nameEn;
  final String nameAr;
  final HabitType type;
  final double target;
  final String unitEn;
  final String unitAr;
  final String icon;
  final int color;
  final bool enabled;
  final bool paused;
  final String weekdays;
  final double? todayTarget;

  String name(bool ar) => ar ? nameAr : nameEn;
  String unit(bool ar) => ar ? unitAr : unitEn;
  double get effectiveTarget => todayTarget ?? target;

  Set<int> get weekdaySet =>
      weekdays.split(',').where((e) => e.isNotEmpty).map(int.parse).toSet();

  bool appliesOn(DateTime day) => enabled && !paused && weekdaySet.contains(day.weekday);

  Habit copyWith({
    int? id,
    String? nameEn,
    String? nameAr,
    HabitType? type,
    double? target,
    String? unitEn,
    String? unitAr,
    String? icon,
    int? color,
    bool? enabled,
    bool? paused,
    String? weekdays,
    double? todayTarget,
    bool clearTodayTarget = false,
  }) =>
      Habit(
        id: id ?? this.id,
        key: key,
        nameEn: nameEn ?? this.nameEn,
        nameAr: nameAr ?? this.nameAr,
        type: type ?? this.type,
        target: target ?? this.target,
        unitEn: unitEn ?? this.unitEn,
        unitAr: unitAr ?? this.unitAr,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        enabled: enabled ?? this.enabled,
        paused: paused ?? this.paused,
        weekdays: weekdays ?? this.weekdays,
        todayTarget: clearTodayTarget ? null : (todayTarget ?? this.todayTarget),
      );

  factory Habit.fromMap(Map<String, Object?> m) => Habit(
        id: m['id'] as int,
        key: m['key'] as String,
        nameEn: m['name_en'] as String,
        nameAr: m['name_ar'] as String,
        type: habitTypeFromDb(m['type'] as String?),
        target: ((m['target'] as num?) ?? 1).toDouble(),
        unitEn: (m['unit_en'] as String?) ?? '',
        unitAr: (m['unit_ar'] as String?) ?? '',
        icon: (m['icon'] as String?) ?? 'spark',
        color: (m['color'] as int?) ?? 0xFF8B7CF6,
        enabled: ((m['enabled'] as int?) ?? 1) == 1,
        paused: ((m['paused'] as int?) ?? 0) == 1,
        weekdays: (m['weekdays'] as String?) ?? '1,2,3,4,5,6,7',
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'key': key,
        'name_en': nameEn,
        'name_ar': nameAr,
        'type': type.name,
        'target': target,
        'unit_en': unitEn,
        'unit_ar': unitAr,
        'icon': icon,
        'color': color,
        'enabled': enabled ? 1 : 0,
        'paused': paused ? 1 : 0,
        'weekdays': weekdays,
      };
}

class HabitLog {
  HabitLog({required this.habitId, required this.date, required this.value, this.note = ''});
  final int habitId;
  final String date;
  final double value;
  final String note;

  factory HabitLog.fromMap(Map<String, Object?> m) => HabitLog(
        habitId: m['habit_id'] as int,
        date: m['date'] as String,
        value: ((m['value'] as num?) ?? 0).toDouble(),
        note: (m['note'] as String?) ?? '',
      );
}

/// One focus session: how long the person actually spent on one activity.
class FocusSession {
  FocusSession({
    required this.id,
    required this.activityId,
    required this.date,
    required this.minutes,
    required this.startedAt,
    this.completed = false,
  });

  final int id;
  final int activityId;
  final String date;
  final int minutes;
  final String startedAt;
  final bool completed;

  factory FocusSession.fromMap(Map<String, Object?> m) => FocusSession(
        id: m['id'] as int,
        activityId: (m['activity_id'] as int?) ?? 0,
        date: (m['date'] as String?) ?? '',
        minutes: ((m['minutes'] as num?) ?? 0).toInt(),
        startedAt: (m['started_at'] as String?) ?? '',
        completed: ((m['completed'] as int?) ?? 0) == 1,
      );
}

class Subject {
  Subject({required this.id, required this.name, required this.color, this.targetHours = 0, this.archived = false, this.sortOrder = 0});
  final int id;
  final String name;
  final int color;
  final double targetHours;
  final bool archived;
  final int sortOrder;

  factory Subject.fromMap(Map<String, Object?> m) => Subject(
        id: m['id'] as int,
        name: m['name'] as String,
        color: (m['color'] as int?) ?? 0xFF8B7CF6,
        targetHours: ((m['target_hours'] as num?) ?? 0).toDouble(),
        archived: ((m['archived'] as int?) ?? 0) == 1,
        sortOrder: (m['sort_order'] as int?) ?? 0,
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'name': name,
        'color': color,
        'target_hours': targetHours,
        'archived': archived ? 1 : 0,
        'sort_order': sortOrder,
      };
}

class Topic {
  Topic({
    required this.id,
    required this.subjectId,
    required this.title,
    this.level = 0,
    this.notes = '',
    this.needsRevision = false,
    this.lastStudied,
  });

  final int id;
  final int subjectId;
  final String title;
  final int level; // 0..5
  final String notes;
  final bool needsRevision;
  final String? lastStudied;

  Topic copyWith({int? level, String? notes, bool? needsRevision, String? lastStudied}) => Topic(
        id: id,
        subjectId: subjectId,
        title: title,
        level: level ?? this.level,
        notes: notes ?? this.notes,
        needsRevision: needsRevision ?? this.needsRevision,
        lastStudied: lastStudied ?? this.lastStudied,
      );

  factory Topic.fromMap(Map<String, Object?> m) => Topic(
        id: m['id'] as int,
        subjectId: m['subject_id'] as int,
        title: m['title'] as String,
        level: (m['level'] as int?) ?? 0,
        notes: (m['notes'] as String?) ?? '',
        needsRevision: ((m['needs_revision'] as int?) ?? 0) == 1,
        lastStudied: m['last_studied'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'subject_id': subjectId,
        'title': title,
        'level': level,
        'notes': notes,
        'needs_revision': needsRevision ? 1 : 0,
        'last_studied': lastStudied,
      };
}

class StudySession {
  StudySession({
    required this.id,
    this.subjectId,
    this.topicId,
    required this.date,
    this.minutes = 0,
    this.objectives = '',
    this.understood = '',
    this.explainable = '',
    this.exercises = '',
    this.weakPoints = '',
    this.questions = '',
    this.nextAction = '',
    this.startedAt,
    this.endedAt,
  });

  final int id;
  final int? subjectId;
  final int? topicId;
  final String date;
  final int minutes;
  final String objectives;
  final String understood;
  final String explainable;
  final String exercises;
  final String weakPoints;
  final String questions;
  final String nextAction;
  final String? startedAt;
  final String? endedAt;

  factory StudySession.fromMap(Map<String, Object?> m) => StudySession(
        id: m['id'] as int,
        subjectId: m['subject_id'] as int?,
        topicId: m['topic_id'] as int?,
        date: m['date'] as String,
        minutes: (m['minutes'] as int?) ?? 0,
        objectives: (m['objectives'] as String?) ?? '',
        understood: (m['understood'] as String?) ?? '',
        explainable: (m['explainable'] as String?) ?? '',
        exercises: (m['exercises'] as String?) ?? '',
        weakPoints: (m['weak_points'] as String?) ?? '',
        questions: (m['questions'] as String?) ?? '',
        nextAction: (m['next_action'] as String?) ?? '',
        startedAt: m['started_at'] as String?,
        endedAt: m['ended_at'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'subject_id': subjectId,
        'topic_id': topicId,
        'date': date,
        'minutes': minutes,
        'objectives': objectives,
        'understood': understood,
        'explainable': explainable,
        'exercises': exercises,
        'weak_points': weakPoints,
        'questions': questions,
        'next_action': nextAction,
        'started_at': startedAt,
        'ended_at': endedAt,
      };
}

class Book {
  Book({
    required this.id,
    required this.title,
    this.author = '',
    this.totalPages = 0,
    this.currentPage = 0,
    this.startDate,
    this.finishDate,
    this.status = 'reading',
    this.notes = '',
  });

  final int id;
  final String title;
  final String author;
  final int totalPages;
  final int currentPage;
  final String? startDate;
  final String? finishDate;
  final String status;
  final String notes;

  double get progress => totalPages <= 0 ? 0 : (currentPage / totalPages).clamp(0.0, 1.0);

  factory Book.fromMap(Map<String, Object?> m) => Book(
        id: m['id'] as int,
        title: m['title'] as String,
        author: (m['author'] as String?) ?? '',
        totalPages: (m['total_pages'] as int?) ?? 0,
        currentPage: (m['current_page'] as int?) ?? 0,
        startDate: m['start_date'] as String?,
        finishDate: m['finish_date'] as String?,
        status: (m['status'] as String?) ?? 'reading',
        notes: (m['notes'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'title': title,
        'author': author,
        'total_pages': totalPages,
        'current_page': currentPage,
        'start_date': startDate,
        'finish_date': finishDate,
        'status': status,
        'notes': notes,
      };
}

class ReadingSession {
  ReadingSession({required this.id, required this.bookId, required this.date, this.pages = 0, this.minutes = 0, this.note = ''});
  final int id;
  final int bookId;
  final String date;
  final int pages;
  final int minutes;
  final String note;

  factory ReadingSession.fromMap(Map<String, Object?> m) => ReadingSession(
        id: m['id'] as int,
        bookId: m['book_id'] as int,
        date: m['date'] as String,
        pages: (m['pages'] as int?) ?? 0,
        minutes: (m['minutes'] as int?) ?? 0,
        note: (m['note'] as String?) ?? '',
      );
}

class QuranLog {
  QuranLog({
    required this.id,
    required this.date,
    this.juz = 0,
    this.completed = false,
    this.startTime,
    this.endTime,
    this.notes = '',
  });
  final int id;
  final String date;
  final double juz;
  final bool completed;
  final String? startTime;
  final String? endTime;
  final String notes;

  factory QuranLog.fromMap(Map<String, Object?> m) => QuranLog(
        id: m['id'] as int,
        date: m['date'] as String,
        juz: ((m['juz'] as num?) ?? 0).toDouble(),
        completed: ((m['completed'] as int?) ?? 0) == 1,
        startTime: m['start_time'] as String?,
        endTime: m['end_time'] as String?,
        notes: (m['notes'] as String?) ?? '',
      );
}

class LectureSession {
  LectureSession({
    required this.id,
    required this.date,
    this.title = '',
    this.minutes = 0,
    this.startedAt,
    this.endedAt,
    this.note = '',
  });
  final int id;
  final String date;
  final String title;
  final int minutes;
  final String? startedAt;
  final String? endedAt;
  final String note;

  factory LectureSession.fromMap(Map<String, Object?> m) => LectureSession(
        id: m['id'] as int,
        date: m['date'] as String,
        title: (m['title'] as String?) ?? '',
        minutes: (m['minutes'] as int?) ?? 0,
        startedAt: m['started_at'] as String?,
        endedAt: m['ended_at'] as String?,
        note: (m['note'] as String?) ?? '',
      );
}

class WorkoutSession {
  WorkoutSession({
    required this.id,
    required this.date,
    this.type = '',
    this.minutes = 0,
    this.startedAt,
    this.endedAt,
    this.note = '',
  });
  final int id;
  final String date;
  final String type;
  final int minutes;
  final String? startedAt;
  final String? endedAt;
  final String note;

  factory WorkoutSession.fromMap(Map<String, Object?> m) => WorkoutSession(
        id: m['id'] as int,
        date: m['date'] as String,
        type: (m['type'] as String?) ?? '',
        minutes: (m['minutes'] as int?) ?? 0,
        startedAt: m['started_at'] as String?,
        endedAt: m['ended_at'] as String?,
        note: (m['note'] as String?) ?? '',
      );
}

class SleepLog {
  SleepLog({required this.id, required this.date, required this.bedMin, required this.wakeMin, this.note = ''});
  final int id;
  final String date;
  final int bedMin;
  final int wakeMin;
  final String note;

  int get minutes {
    var diff = wakeMin - bedMin;
    if (diff <= 0) diff += 1440;
    return diff;
  }

  factory SleepLog.fromMap(Map<String, Object?> m) => SleepLog(
        id: m['id'] as int,
        date: m['date'] as String,
        bedMin: (m['bed_min'] as int?) ?? 1380,
        wakeMin: (m['wake_min'] as int?) ?? 360,
        note: (m['note'] as String?) ?? '',
      );
}

class DailyReview {
  DailyReview({
    required this.id,
    required this.date,
    this.productivity = 3,
    this.accomplished = '',
    this.failed = '',
    this.obstacle = '',
    this.achievement = '',
    this.improve = '',
  });

  final int id;
  final String date;
  final int productivity;
  final String accomplished;
  final String failed;
  final String obstacle;
  final String achievement;
  final String improve;

  factory DailyReview.fromMap(Map<String, Object?> m) => DailyReview(
        id: m['id'] as int,
        date: m['date'] as String,
        productivity: (m['productivity'] as int?) ?? 3,
        accomplished: (m['accomplished'] as String?) ?? '',
        failed: (m['failed'] as String?) ?? '',
        obstacle: (m['obstacle'] as String?) ?? '',
        achievement: (m['achievement'] as String?) ?? '',
        improve: (m['improve'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'date': date,
        'productivity': productivity,
        'accomplished': accomplished,
        'failed': failed,
        'obstacle': obstacle,
        'achievement': achievement,
        'improve': improve,
      };
}

class Task {
  Task({required this.id, required this.title, this.note = '', this.dueDate, this.done = false, this.createdDate = ''});
  final int id;
  final String title;
  final String note;
  final String? dueDate;
  final bool done;
  final String createdDate;

  factory Task.fromMap(Map<String, Object?> m) => Task(
        id: m['id'] as int,
        title: m['title'] as String,
        note: (m['note'] as String?) ?? '',
        dueDate: m['due_date'] as String?,
        done: ((m['done'] as int?) ?? 0) == 1,
        createdDate: (m['created_date'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'title': title,
        'note': note,
        'due_date': dueDate,
        'done': done ? 1 : 0,
        'created_date': createdDate,
      };
}

class Reminder {
  Reminder({
    required this.id,
    required this.kind,
    required this.title,
    required this.timeMin,
    this.weekdays = '1,2,3,4,5,6,7',
    this.enabled = true,
    this.refId,
  });

  final int id;
  final String kind; // activity | habit | sleep | wake | study
  final String title;
  final int timeMin;
  final String weekdays;
  final bool enabled;

  /// For activity reminders, the activity this reminder belongs to, so the
  /// notification's "done" action can tick the right thing.
  final int? refId;

  factory Reminder.fromMap(Map<String, Object?> m) => Reminder(
        id: m['id'] as int,
        kind: m['kind'] as String,
        title: m['title'] as String,
        timeMin: (m['time_min'] as int?) ?? 0,
        weekdays: (m['weekdays'] as String?) ?? '1,2,3,4,5,6,7',
        enabled: ((m['enabled'] as int?) ?? 1) == 1,
        refId: m['ref_id'] as int?,
      );

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'kind': kind,
        'title': title,
        'time_min': timeMin,
        'weekdays': weekdays,
        'enabled': enabled ? 1 : 0,
        'ref_id': refId,
      };
}

/// The local profile: a name and an optional photo. Device-only, no account.
class Profile {
  const Profile({this.name = '', this.photoName, this.photoPath});

  /// What the person typed. Empty means "no name yet".
  final String name;

  /// File name stored in the app documents folder (portable across restores).
  final String? photoName;

  /// Absolute path resolved at load time; never stored.
  final String? photoPath;

  static const empty = Profile();

  bool get hasName => name.trim().isNotEmpty;
  bool get hasPhoto => photoPath != null && photoPath!.isNotEmpty;

  /// First letters of up to two words, for the fallback avatar.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '·';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Profile copyWith({String? name, String? photoName, String? photoPath, bool clearPhoto = false}) => Profile(
        name: name ?? this.name,
        photoName: clearPhoto ? null : (photoName ?? this.photoName),
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      );

  factory Profile.fromMap(Map<String, Object?> m) => Profile(
        name: (m['name'] as String?) ?? '',
        photoName: m['photo_name'] as String?,
      );

  Map<String, Object?> toMap() => {
        'id': 1,
        'name': name,
        'photo_name': photoName,
        'updated_at': DateTime.now().toIso8601String(),
      };
}
