import 'dart:io';
import 'dart:typed_data';

import 'package:dayflow/app/theme/app_theme.dart';
import 'package:dayflow/core/models/models.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:dayflow/features/analytics/analytics_screen.dart';
import 'package:dayflow/features/dashboard/dashboard_screen.dart';
import 'package:dayflow/features/habits/habits_screen.dart';
import 'package:dayflow/features/my_day/my_day_screen.dart';
import 'package:dayflow/features/onboarding/onboarding_screen.dart';
import 'package:dayflow/features/quran/quran_screen.dart';
import 'package:dayflow/features/settings/settings_screen.dart';
import 'package:dayflow/features/study/study_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Renders every primary screen with real fonts so layout, RTL and typography
/// can be inspected, and so a screen that cannot build fails the suite.
class _FakeStore extends AppStore {
  _FakeStore(this.initial);

  final AppState initial;

  @override
  Future<AppState> build() async => initial;
}

String _k(DateTime d) => dateKey(d);

AppState buildState({String locale = 'en', Profile profile = Profile.empty}) {
  final now = DateTime.now();
  final today = _k(now);

  final categories = [
    CategoryDef(id: 1, key: 'study', nameEn: 'Study', nameAr: 'دراسة', color: 0xFF8B7CF6, icon: 'book'),
    CategoryDef(id: 2, key: 'quran', nameEn: 'Quran', nameAr: 'قرآن', color: 0xFF4CC38A, icon: 'quran'),
    CategoryDef(id: 3, key: 'lecture', nameEn: 'Religious Lectures', nameAr: 'محاضرات دينية', color: 0xFF56A8F5, icon: 'headphones'),
    CategoryDef(id: 4, key: 'gym', nameEn: 'Gym', nameAr: 'جيم', color: 0xFFF0B45C, icon: 'dumbbell'),
    CategoryDef(id: 5, key: 'reading', nameEn: 'Reading', nameAr: 'قراءة', color: 0xFFE86FA6, icon: 'book_open'),
    CategoryDef(id: 6, key: 'break', nameEn: 'Break', nameAr: 'راحة', color: 0xFF5AC8B0, icon: 'coffee'),
    CategoryDef(id: 7, key: 'personal', nameEn: 'Personal', nameAr: 'شخصي', color: 0xFF9AA1B4, icon: 'user'),
  ];

  final activities = <Activity>[
    Activity(id: 1, title: 'Quran — 1 Juz', description: 'Read one complete Juz.', category: 'quran', startMin: 330, durationMin: 60, createdDate: today, isFixed: true),
    Activity(id: 2, title: 'Gym session', description: 'Push day, 5 exercises.', category: 'gym', startMin: 390, durationMin: 60, createdDate: today),
    Activity(id: 3, title: 'Breakfast', description: 'Slow breakfast, no screens.', category: 'break', startMin: 450, durationMin: 30, createdDate: today),
    Activity(id: 4, title: 'Deep study — C# / .NET', description: 'Focus block: one topic, no context switching.', category: 'study', startMin: 480, durationMin: 120, createdDate: today, isFixed: true),
    Activity(id: 5, title: 'WorkFlow project', description: 'Build the business management system.', category: 'study', startMin: 780, durationMin: 90, createdDate: today),
    Activity(id: 6, title: 'Reading', description: 'Read your current book.', category: 'reading', startMin: 930, durationMin: 45, createdDate: today),
    Activity(id: 7, title: 'Religious lecture', description: 'Listen and take notes.', category: 'lecture', startMin: 1005, durationMin: 90, createdDate: today),
    Activity(id: 8, title: 'Daily review', description: 'Close the day in two minutes.', category: 'personal', startMin: 1275, durationMin: 15, createdDate: today),
  ];

  final logs = <int, ActivityLog>{
    1: ActivityLog(id: 1, activityId: 1, date: today, status: ActivityStatus.completed, minutesDone: 60),
    2: ActivityLog(id: 2, activityId: 2, date: today, status: ActivityStatus.completed, minutesDone: 55),
    4: ActivityLog(id: 3, activityId: 4, date: today, status: ActivityStatus.inProgress, startedAt: now.subtract(const Duration(minutes: 34)).toIso8601String()),
  };

  final habits = <Habit>[
    Habit(id: 1, key: 'quran', nameEn: 'Quran', nameAr: 'القرآن', type: HabitType.quantity, target: 1, unitEn: 'Juz', unitAr: 'جزء', icon: 'quran', color: 0xFF4CC38A),
    Habit(id: 2, key: 'lecture', nameEn: 'Religious lectures', nameAr: 'المحاضرات الدينية', type: HabitType.duration, target: 90, unitEn: 'min', unitAr: 'دقيقة', icon: 'headphones', color: 0xFF56A8F5),
    Habit(id: 3, key: 'gym', nameEn: 'Gym', nameAr: 'الجيم', type: HabitType.duration, target: 60, unitEn: 'min', unitAr: 'دقيقة', icon: 'dumbbell', color: 0xFFF0B45C, weekdays: '1,3,5,6'),
    Habit(id: 4, key: 'study', nameEn: 'Technical study', nameAr: 'الدراسة التقنية', type: HabitType.duration, target: 240, unitEn: 'min', unitAr: 'دقيقة', icon: 'book', color: 0xFF8B7CF6),
    Habit(id: 5, key: 'reading', nameEn: 'Reading', nameAr: 'القراءة', type: HabitType.quantity, target: 20, unitEn: 'pages', unitAr: 'صفحة', icon: 'book_open', color: 0xFFE86FA6),
  ];

  final habitLogs = <HabitLog>[
    HabitLog(habitId: 1, date: today, value: 1),
    HabitLog(habitId: 2, date: today, value: 45),
    HabitLog(habitId: 3, date: today, value: 60),
    HabitLog(habitId: 4, date: today, value: 120),
    HabitLog(habitId: 5, date: today, value: 15),
    for (var i = 1; i < 9; i++) HabitLog(habitId: 1, date: _k(now.subtract(Duration(days: i))), value: i % 4 == 0 ? 0 : 1),
    for (var i = 1; i < 9; i++) HabitLog(habitId: 4, date: _k(now.subtract(Duration(days: i))), value: i.isEven ? 240 : 150),
  ];

  final subjects = [
    Subject(id: 1, name: 'C# Fundamentals', color: 0xFF8B7CF6),
    Subject(id: 2, name: 'ASP.NET Core Web API', color: 0xFF56A8F5),
    Subject(id: 3, name: 'SQL Server', color: 0xFF4CC38A),
    Subject(id: 4, name: 'WorkFlow Project', color: 0xFF7C8CF8),
  ];
  final topics = [
    Topic(id: 1, subjectId: 1, title: 'OOP principles', level: 5),
    Topic(id: 2, subjectId: 1, title: 'LINQ', level: 3),
    Topic(id: 3, subjectId: 1, title: 'Async / Await', level: 2, needsRevision: true),
    Topic(id: 4, subjectId: 2, title: 'Dependency Injection', level: 4),
  ];

  final sessions = [
    StudySession(id: 1, subjectId: 1, topicId: 2, date: today, minutes: 120, objectives: 'LINQ query syntax and deferred execution'),
    StudySession(id: 2, subjectId: 2, topicId: 4, date: _k(now.subtract(const Duration(days: 1))), minutes: 90, objectives: 'DI lifetimes'),
  ];

  final books = [Book(id: 1, title: 'Clean Architecture', author: 'Robert C. Martin', totalPages: 432, currentPage: 180, startDate: _k(now.subtract(const Duration(days: 12))), status: 'reading')];
  final reading = [ReadingSession(id: 1, bookId: 1, date: today, pages: 15, minutes: 40)];

  final quran = [
    for (var i = 0; i < 9; i++)
      QuranLog(id: i + 1, date: _k(now.subtract(Duration(days: i))), juz: 1, completed: i % 4 != 0, startTime: '330', endTime: '390'),
  ];

  final lectures = [
    LectureSession(id: 1, date: today, title: 'Seerah — episode 12', minutes: 45),
    LectureSession(id: 2, date: _k(now.subtract(const Duration(days: 1))), title: 'Fiqh of worship', minutes: 90),
  ];
  final workouts = [
    WorkoutSession(id: 1, date: today, type: 'Push', minutes: 55),
    WorkoutSession(id: 2, date: _k(now.subtract(const Duration(days: 2))), type: 'Legs', minutes: 62),
  ];
  final sleep = [SleepLog(id: 1, date: today, bedMin: 1350, wakeMin: 300)];

  final reminders = [
    Reminder(id: 1, kind: 'wake', title: 'Wake up', timeMin: 300),
    Reminder(id: 2, kind: 'activity', title: 'Quran — 1 Juz', timeMin: 330),
    Reminder(id: 3, kind: 'sleep', title: 'Wind down for sleep', timeMin: 1290),
  ];

  final tasks = [Task(id: 1, title: 'Renew gym membership', createdDate: today, dueDate: today)];

  return AppState(
    settings: {
      'locale': locale,
      'theme': 'dark',
      'onboarded': '1',
      'wake_min': '300',
      'bed_min': '1320',
      'study_target_min': '240',
      'reading_goal': '20',
      'notifications': '1',
      'plan_start': _k(now.subtract(const Duration(days: 6))),
      'gym_days': '1,3,5,6',
    },
    categories: categories,
    activities: activities,
    todayLogs: logs,
    activityLogHistory: logs.values.toList(),
    habits: habits,
    habitLogs: habitLogs,
    subjects: subjects,
    topics: topics,
    studySessions: sessions,
    books: books,
    readingSessions: reading,
    quranLogs: quran,
    lectureSessions: lectures,
    workoutSessions: workouts,
    sleepLogs: sleep,
    reviews: const [],
    tasks: tasks,
    reminders: reminders,
    profile: profile,
  );
}

Future<void> loadFontsForTests() => _loadFonts();

Future<void> _loadFonts() async {
  final plex = FontLoader('PlexArabic');
  for (final f in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    final data = await rootBundle.load(f);
    plex.addFont(Future.value(data));
  }
  await plex.load();

  // Material icons, so glyphs render instead of empty boxes.
  final iconFile = File('${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

Widget wrap(Widget child, AppState state, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: [
      appStoreProvider.overrideWith(() => _FakeStore(state)),
      ...overrides,
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.dark),
      locale: Locale(state.isArabic ? 'ar' : 'en'),
      builder: (context, widget) => Directionality(
        textDirection: state.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: widget!,
      ),
      home: child,
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await _loadFonts();
  });

  final screens = <String, Widget Function()>{
    'dashboard': () => const DashboardScreen(),
    'my_day': () => const MyDayScreen(),
    'habits': () => const HabitsScreen(),
    'analytics': () => const AnalyticsScreen(),
    'settings': () => const SettingsScreen(),
    'quran': () => const QuranScreen(),
    'study': () => const StudyScreen(),
    'onboarding': () => const OnboardingScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('renders ${entry.key} (en)', (tester) async {
      tester.view.physicalSize = const Size(1236, 2745);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(wrap(entry.value(), buildState()));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${entry.key}_en.png'));
    });
  }


  testWidgets('renders dashboard with a profile (name + photo)', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final photo = File('test/fixtures/avatar.png').absolute.path;
    final profile = Profile(name: 'Sample User', photoName: 'avatar.png', photoPath: photo);
    await tester.runAsync(() async {
      await tester.pumpWidget(wrap(const DashboardScreen(), buildState(profile: profile)));
      await precacheImage(FileImage(File(photo)), tester.element(find.byType(DashboardScreen)));
      await tester.pump();
    });
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/dashboard_profile_en.png'));
  });

  testWidgets('renders dashboard with a profile in Arabic (RTL)', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final photo = File('test/fixtures/avatar.png').absolute.path;
    final profile = Profile(name: 'مستخدم تجريبي', photoName: 'avatar.png', photoPath: photo);
    await tester.runAsync(() async {
      await tester.pumpWidget(wrap(const DashboardScreen(), buildState(locale: 'ar', profile: profile)));
      await precacheImage(FileImage(File(photo)), tester.element(find.byType(DashboardScreen)));
      await tester.pump();
    });
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/dashboard_profile_ar.png'));
  });

  testWidgets('renders dashboard in Arabic (RTL)', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const DashboardScreen(), buildState(locale: 'ar')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/dashboard_ar.png'));
  });

  testWidgets('renders habits in Arabic (RTL)', (tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const HabitsScreen(), buildState(locale: 'ar')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/habits_ar.png'));
  });
}
