import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../config.dart';
import '../models/models.dart';

/// Local SQLite database. Offline-first: everything lives on the device.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const int schemaVersion = 5;

  /// Test seam: lets a test open a database with the share build's neutral
  /// first run without compiling a share build.
  static bool shareSeedForTests = false;

  static Future<AppDatabase> open({String? path}) async {
    // On the web there is no native SQLite: the same schema runs on sqlite3
    // compiled to WebAssembly, stored in the browser's IndexedDB.
    if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
    final dbPath = path ?? p.join(await getDatabasesPath(), 'dayflow.db');
    final database = await openDatabase(
      dbPath,
      version: schemaVersion,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, v) async {
        await _createSchema(d);
        await _seed(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          // v2 adds the flexible-goal override column on habits.
          await d.execute('ALTER TABLE habits ADD COLUMN today_target REAL');
          await d.execute('ALTER TABLE habits ADD COLUMN today_target_date TEXT');
        }
        if (oldV < 4) {
          // v4 adds the local profile (name + photo). Nothing is reseeded: an
          // existing install keeps every activity, habit and log it already has.
          await d.execute(_profileTable);
          await d.execute("INSERT OR IGNORE INTO profile (id, name) VALUES (1, '')");
        }
        if (oldV < 5) {
          // v5 adds the focus sessions log (the countdown timer).
          await d.execute(_focusTable);
        }
        if (oldV < 3) {
          // v3 links an activity reminder to its activity so the notification's
          // "done" action can complete the right one.
          await d.execute('ALTER TABLE reminders ADD COLUMN ref_id INTEGER');
          await d.execute('''
            UPDATE reminders SET ref_id = (
              SELECT id FROM activities WHERE activities.title = reminders.title
            ) WHERE ref_id IS NULL''');
        }
      },
    );
    return AppDatabase._(database);
  }

  Future<void> close() => db.close();

  /// Focus timer sessions: one row per finished or cancelled countdown.
  static const String _focusTable = '''
      CREATE TABLE IF NOT EXISTS focus_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        minutes INTEGER NOT NULL DEFAULT 0,
        started_at TEXT NOT NULL DEFAULT '',
        completed INTEGER NOT NULL DEFAULT 0
      )''';

  /// Local profile row (single row, id = 1). Device-only, never synced.
  static const String _profileTable = '''
      CREATE TABLE IF NOT EXISTS profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        name TEXT NOT NULL DEFAULT '',
        photo_name TEXT,
        updated_at TEXT
      )''';

  static Future<void> _createSchema(Database d) async {
    final b = d.batch();
    b.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
    b.execute(_profileTable);
    b.execute(_focusTable);
    b.insert('profile', {'id': 1, 'name': '', 'photo_name': null});
    b.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        name_en TEXT NOT NULL,
        name_ar TEXT NOT NULL,
        color INTEGER NOT NULL,
        icon TEXT NOT NULL
      )''');
    b.execute('''
      CREATE TABLE activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL,
        start_min INTEGER NOT NULL,
        duration_min INTEGER NOT NULL,
        recurrence TEXT NOT NULL DEFAULT 'daily',
        priority INTEGER NOT NULL DEFAULT 1,
        reminder_min INTEGER,
        enabled INTEGER NOT NULL DEFAULT 1,
        is_fixed INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        created_date TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )''');
    b.execute('''
      CREATE TABLE activity_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_id INTEGER NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'not_started',
        minutes_done INTEGER NOT NULL DEFAULT 0,
        started_at TEXT,
        ended_at TEXT,
        notes TEXT NOT NULL DEFAULT '',
        UNIQUE(activity_id, date)
      )''');
    b.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        name_en TEXT NOT NULL,
        name_ar TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'duration',
        target REAL NOT NULL DEFAULT 1,
        unit_en TEXT NOT NULL DEFAULT '',
        unit_ar TEXT NOT NULL DEFAULT '',
        icon TEXT NOT NULL DEFAULT 'spark',
        color INTEGER NOT NULL DEFAULT 4287335670,
        enabled INTEGER NOT NULL DEFAULT 1,
        paused INTEGER NOT NULL DEFAULT 0,
        weekdays TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
        today_target REAL,
        today_target_date TEXT
      )''');
    b.execute('''
      CREATE TABLE habit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        value REAL NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        UNIQUE(habit_id, date)
      )''');
    b.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color INTEGER NOT NULL DEFAULT 4287335670,
        target_hours REAL NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )''');
    b.execute('''
      CREATE TABLE topics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        level INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        needs_revision INTEGER NOT NULL DEFAULT 0,
        last_studied TEXT
      )''');
    b.execute('''
      CREATE TABLE study_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id INTEGER,
        topic_id INTEGER,
        date TEXT NOT NULL,
        minutes INTEGER NOT NULL DEFAULT 0,
        objectives TEXT NOT NULL DEFAULT '',
        understood TEXT NOT NULL DEFAULT '',
        explainable TEXT NOT NULL DEFAULT '',
        exercises TEXT NOT NULL DEFAULT '',
        weak_points TEXT NOT NULL DEFAULT '',
        questions TEXT NOT NULL DEFAULT '',
        next_action TEXT NOT NULL DEFAULT '',
        started_at TEXT,
        ended_at TEXT
      )''');
    b.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        author TEXT NOT NULL DEFAULT '',
        total_pages INTEGER NOT NULL DEFAULT 0,
        current_page INTEGER NOT NULL DEFAULT 0,
        start_date TEXT,
        finish_date TEXT,
        status TEXT NOT NULL DEFAULT 'reading',
        notes TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE reading_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL REFERENCES books(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        pages INTEGER NOT NULL DEFAULT 0,
        minutes INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE quran_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        juz REAL NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        start_time TEXT,
        end_time TEXT,
        notes TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE lecture_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        title TEXT NOT NULL DEFAULT '',
        minutes INTEGER NOT NULL DEFAULT 0,
        started_at TEXT,
        ended_at TEXT,
        note TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE workout_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT '',
        minutes INTEGER NOT NULL DEFAULT 0,
        started_at TEXT,
        ended_at TEXT,
        note TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE sleep_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        bed_min INTEGER NOT NULL,
        wake_min INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE daily_reviews (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        productivity INTEGER NOT NULL DEFAULT 3,
        accomplished TEXT NOT NULL DEFAULT '',
        failed TEXT NOT NULL DEFAULT '',
        obstacle TEXT NOT NULL DEFAULT '',
        achievement TEXT NOT NULL DEFAULT '',
        improve TEXT NOT NULL DEFAULT ''
      )''');
    b.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        due_date TEXT,
        done INTEGER NOT NULL DEFAULT 0,
        created_date TEXT NOT NULL
      )''');
    b.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kind TEXT NOT NULL,
        title TEXT NOT NULL,
        time_min INTEGER NOT NULL,
        weekdays TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
        enabled INTEGER NOT NULL DEFAULT 1,
        ref_id INTEGER
      )''');
    b.execute('CREATE INDEX idx_activity_logs_date ON activity_logs(date)');
    b.execute('CREATE INDEX idx_habit_logs_date ON habit_logs(date)');
    b.execute('CREATE INDEX idx_study_sessions_date ON study_sessions(date)');
    await b.commit(noResult: true);
  }

  /// Re-runs the default seed on a wiped database (Settings → Start fresh).
  static Future<void> seedDatabase(Database d) => _seed(d);

  static Future<void> _seed(Database d) async {
    final today = dateKey(DateTime.now());
    // The default first run is the neutral day: generic categories, an ordinary
    // working day, and no personal data. Nothing here is written for one person.
    await _seedNeutralDay(d, today);
  }

  /// Wipe all user data and reseed. Used by "reset onboarding" and import rollback.
  Future<void> resetAll() async {
    await db.transaction((txn) async {
      for (final t in [
        'activity_logs', 'habit_logs', 'study_sessions', 'reading_sessions', 'quran_logs',
        'lecture_sessions', 'workout_sessions', 'sleep_logs', 'daily_reviews', 'tasks',
        'reminders', 'topics', 'subjects', 'books', 'activities', 'habits', 'categories', 'settings',
      ]) {
        await txn.delete(t);
      }
    });
    await _createSchemaSafe();
    await _seed(db);
  }

  Future<void> _createSchemaSafe() async {
    // Tables already exist; only seed again.
  }

  /// The first-run day for the share build: ordinary, generic, nothing personal.
  static Future<void> _seedNeutralDay(Database d, String today) async {
    // Categories carry the Arabic names the day chips show; without them the
    // chip falls back to the raw key ("work") inside an Arabic screen.
    const cats = [
      ['study', 'Study', 'دراسة', 0xFF8B7CF6, 'book'],
      ['work', 'Work', 'عمل', 0xFF7C8CF8, 'briefcase'],
      ['personal', 'Personal', 'شخصي', 0xFF9AA1B4, 'user'],
      ['sleep', 'Sleep', 'نوم', 0xFF6F7BB6, 'moon'],
      ['break', 'Break', 'راحة', 0xFF5AC8B0, 'coffee'],
      ['reading', 'Reading', 'قراءة', 0xFFE86FA6, 'book_open'],
      ['custom', 'Custom', 'مخصص', 0xFFB0A0F0, 'spark'],
    ];
    for (final c in cats) {
      await d.insert('categories', {'key': c[0], 'name_en': c[1], 'name_ar': c[2], 'color': c[3], 'icon': c[4]});
    }

    const acts = <List<Object?>>[
      ['Wake up', 'الاستيقاظ', 'Water, daylight, a quiet start.', 'personal', 390, 30, 1, 1],
      ['Breakfast', 'الإفطار', 'Slow breakfast, no screens.', 'break', 420, 30, 0, 0],
      ['Focused work or study', 'عمل أو دراسة مركّزة', 'One block, one task, no switching.', 'study', 480, 120, 1, 0],
      ['Short break', 'استراحة قصيرة', 'Stand up, stretch, water.', 'break', 600, 15, 0, 0],
      ['Second work block', 'جلسة عمل ثانية', 'Continue where you stopped.', 'study', 615, 105, 0, 0],
      ['Lunch & rest', 'الغداء والراحة', 'Eat, walk, reset.', 'break', 720, 45, 0, 0],
      ['Personal tasks', 'مهام شخصية', 'Errands and admin.', 'personal', 780, 60, 0, 0],
      ['Reading', 'القراءة', 'A chapter of your current book.', 'reading', 840, 45, 0, 0],
      ['Work or study', 'عمل أو دراسة', 'The last block of the day.', 'work', 900, 90, 0, 0],
      ['Daily review', 'المراجعة اليومية', 'Close the day in two minutes.', 'personal', 1260, 15, 0, 0],
      ['Sleep', 'النوم', 'Bedtime target.', 'sleep', 1320, 480, 1, 1],
    ];
    var order = 0;
    for (final a in acts) {
      await d.insert('activities', {
        'title': a[0],
        'description': a[2],
        'category': a[3],
        'start_min': a[4],
        'duration_min': a[5],
        'priority': a[6],
        'is_fixed': a[7],
        'recurrence': 'daily',
        'enabled': 1,
        'created_date': today,
        'sort_order': order++,
      });
    }

    const habits = <List<Object?>>[
      ['reading', 'Reading', 'القراءة', 'quantity', 20.0, 'pages', 'صفحة', 'book_open', 0xFFE86FA6, '1,2,3,4,5,6,7'],
      ['walking', 'Walking', 'المشي', 'duration', 30.0, 'min', 'دقيقة', 'target', 0xFF4CC38A, '1,2,3,4,5,6,7'],
      ['study', 'Study', 'الدراسة', 'duration', 120.0, 'min', 'دقيقة', 'book', 0xFF8B7CF6, '1,2,3,4,5'],
    ];
    for (final h in habits) {
      await d.insert('habits', {
        'key': h[0],
        'name_en': h[1],
        'name_ar': h[2],
        'type': h[3],
        'target': h[4],
        'unit_en': h[5],
        'unit_ar': h[6],
        'icon': h[7],
        'color': h[8],
        'weekdays': h[9],
        'enabled': 1,
        'paused': 0,
      });
    }

    await d.insert('subjects', {'name': 'Study', 'color': 0xFF8B7CF6, 'sort_order': 0});
    final sid = (await d.query('subjects', limit: 1)).first['id'] as int;
    for (final t in ['Topic one', 'Topic two', 'Topic three']) {
      await d.insert('topics', {'subject_id': sid, 'title': t, 'level': 0});
    }

    await d.insert('reminders', {
      'title': 'Wake up',
      'kind': 'wake',
      'time_min': 390,
      'weekdays': '1,2,3,4,5,6,7',
      'enabled': 1,
    });
    await d.insert('reminders', {
      'title': 'Daily review',
      'kind': 'custom',
      'time_min': 1260,
      'weekdays': '1,2,3,4,5,6,7',
      'enabled': 1,
    });
  }
}