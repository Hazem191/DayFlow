import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/state/app_store.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/daily_review/daily_review_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/focus/focus_screen.dart';
import '../features/focus/focus_stats_screen.dart';
import '../features/guide/guide_screen.dart';
import '../features/gym/gym_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/lectures/lecture_screen.dart';
import '../features/my_day/activity_editor_screen.dart';
import '../features/my_day/my_day_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/quran/quran_screen.dart';
import '../features/reading/reading_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/sleep/sleep_screen.dart';
import '../features/study/study_screen.dart';
import '../features/study/subject_detail_screen.dart';
import '../features/tasks/tasks_screen.dart';

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(appStoreProvider, (_, __) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final stateValue = ref.read(appStoreProvider).valueOrNull;
      if (stateValue == null) return null;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!stateValue.onboarded && !atOnboarding) return '/onboarding';
      if (stateValue.onboarded && atOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/guide', builder: (context, state) => const GuideScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/habits', builder: (context, state) => const HabitsScreen()),
            GoRoute(path: '/focus', builder: (context, state) => const FocusScreen()),
            GoRoute(path: '/focus/stats', builder: (context, state) => const FocusStatsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/progress', builder: (context, state) => const AnalyticsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
          ]),
        ],
      ),
      GoRoute(path: '/day', builder: (context, state) => const MyDayScreen()),
      GoRoute(path: '/activity/new', builder: (context, state) => const ActivityEditorScreen()),
      GoRoute(
        path: '/activity/:id',
        builder: (context, state) => ActivityEditorScreen(
          activityId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(path: '/quran', builder: (context, state) => const QuranScreen()),
      GoRoute(path: '/lectures', builder: (context, state) => const LectureScreen()),
      GoRoute(path: '/gym', builder: (context, state) => const GymScreen()),
      GoRoute(path: '/reading', builder: (context, state) => const ReadingScreen()),
      GoRoute(path: '/sleep', builder: (context, state) => const SleepScreen()),
      GoRoute(path: '/study', builder: (context, state) => const StudyScreen()),
      GoRoute(
        path: '/study/:id',
        builder: (context, state) => SubjectDetailScreen(
          subjectId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(path: '/review', builder: (context, state) => const DailyReviewScreen()),
      GoRoute(path: '/tasks', builder: (context, state) => const TasksScreen()),
    ],
  );
});
