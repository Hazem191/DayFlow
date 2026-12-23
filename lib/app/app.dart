import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/notification_service.dart';
import '../core/services/widget_bridge.dart';
import '../core/state/app_store.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class DayflowApp extends ConsumerStatefulWidget {
  const DayflowApp({super.key});

  @override
  ConsumerState<DayflowApp> createState() => _DayflowAppState();
}

class _DayflowAppState extends ConsumerState<DayflowApp> {
  @override
  Widget build(BuildContext context) {
    // Keep the OS-level reminder schedule in sync with the user's settings.
    ref.listen(appStoreProvider, (previous, next) {
      final state = next.valueOrNull;
      if (state == null) return;
      if (previous?.valueOrNull?.reminders == state.reminders &&
          previous?.valueOrNull?.notificationsOn == state.notificationsOn) {
        return;
      }
      if (!state.notificationsOn) {
        NotificationService.instance.cancelAll();
      } else {
        NotificationService.instance.syncReminders(state.reminders, arabic: state.isArabic);
      }
      // Keep the home-screen widget in step with what the app shows.
      WidgetBridge.pushFromState(state);
    });

    final store = ref.watch(appStoreProvider);
    final state = store.valueOrNull;
    final locale = Locale(state?.isArabic == true ? 'ar' : 'en');
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'DAYFLOW',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: state?.themeMode ?? ThemeMode.dark,
      routerConfig: router,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Clamp text scaling so the layout survives very large system fonts.
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.25),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
