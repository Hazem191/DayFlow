# DAYFLOW

**A personal life operating system for Android.** One calm place for technical study, the WorkFlow
project, Quran, religious lectures, gym, reading, sleep, personal tasks and the daily review.

Built with Flutter + Material 3, Riverpod, GoRouter, SQLite (sqflite) and real Android local
notifications. Fully offline: no account, no backend, no cloud AI. Arabic (RTL) and English are
first-class languages, and the app ships in a dark-first design system with a light theme available.

---

## 1. Install the APK

```
DAYFLOW-1.0.0-release.apk   43 MB, universal (arm64-v8a + armeabi-v7a)
package com.dayflow.dayflow   versionName 1.0.0   minSdk 24   targetSdk 36
sha256 794e49cbeaa3bb2b746aef24a9ea2f87e9e61d4437d6d803fe816e8729a41e7c
```

On the phone: open the APK file, allow "Install unknown apps" for the file manager or browser when
asked, then install. Android 7.0 (API 24) or newer, 32-bit and 64-bit phones.

Verified after the build: `apksigner verify` passes (signed with the DAYFLOW release key below),
`aapt2 dump badging` reports `com.dayflow.dayflow`, label `DAYFLOW`, `native-code: arm64-v8a,
armeabi-v7a`, and both ABIs carry `libapp.so` + `libflutter.so` (a real AOT release build).

First launch opens a short onboarding flow: language, theme, wake-up and bedtime, study target,
workout days, which habits to track, and notification permission. Everything chosen there is
editable later in **Profile / Settings**.

## 2. Build from source

Requirements: Flutter 3.50+ (Dart 3.14+), JDK 17, Android SDK with platform 36 and build-tools 36.

```bash
# 1. Point Flutter at the SDKs
export JAVA_HOME=/path/to/jdk-17
export ANDROID_SDK_ROOT=/path/to/android-sdk
export PATH="$JAVA_HOME/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH"

# 2. Fetch packages
flutter pub get

# 3. Analyse and test
flutter analyze
flutter test

# 4. Build the release APK (universal, both phone ABIs)
flutter build apk --release --target-platform android-arm,android-arm64
# output: build/app/outputs/flutter-apk/app-release.apk

# Optional: split per-ABI APKs (smaller downloads)
flutter build apk --release --split-per-abi
```

Release builds are signed with a keystore that stays outside this repository. The signing
settings are read from `android/key.properties`, which is git-ignored, together with the keystore
file itself. To build a signed release of your own, create a keystore with `keytool` and add your
own `android/key.properties`:

```
storeFile=../../your-release.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Keep that keystore: Android only accepts an update that is signed with the same key.

`applicationId` is `com.dayflow.dayflow`, `minSdk 23`, `compileSdk`/`targetSdk` follow Flutter
defaults (36). Core library desugaring is enabled for the notification plugin.

## 3. Project layout

```
lib/
  main.dart                     app bootstrap (database, notifications)
  app/
    app.dart                    MaterialApp.router, locale, theme mode
    router.dart                 GoRouter: 5-tab shell + module routes
    theme/app_theme.dart        design tokens, AppPalette, Material 3 theme
    l10n/strings.dart           English + Arabic strings (S class)
  core/
    db/app_database.dart        SQLite schema (v2), migrations, seed data
    models/models.dart          every entity + helpers (dates, statuses, recurrence)
    repo/repository.dart        all queries, backup/restore validation
    state/app_store.dart        Riverpod AsyncNotifier: one loaded AppState + mutations
    services/notification_service.dart   real local notifications
    services/backup_service.dart         JSON export / import through the file picker
    widgets/widgets.dart        cards, rings, heatmaps, bars, sheets, dialogs
    widgets/session_timer.dart  reusable stopwatch for study / lecture / gym
  features/
    onboarding/ dashboard/ my_day/ habits/ study/ quran/ lectures/ gym/
    reading/ sleep/ analytics/ daily_review/ settings/ tasks/ shell/
```

## 4. Data and privacy

* Everything is stored in a local SQLite file (`dayflow.db`) on the device.
* No network calls, no analytics, no accounts. The APK has no internet permission.
* **Settings → Backup & restore** exports a JSON file to the app documents folder
  (`backups/dayflow-<timestamp>.json`) and imports one back. Imports are validated
  (`app`, `schema`, table shapes) before anything is replaced, and run in a single transaction.
* A backup from a newer schema version is refused rather than half-applied.

## 4.1 Profile and personal onboarding

DAYFLOW is meant to be handed to other people, so nothing about the author's routine is forced on
anyone.

* **Profile** (schema v4): a name and an optional photo, stored in a local `profile` row plus a file
  in the app documents folder. No account, no upload. The name is used in the dashboard greeting and
  in the daily review and analytics headers; without a photo the avatar shows initials.
* **What is in your day** (onboarding step): Quran, lectures, gym, study, reading, work and sleep,
  each with its own switch, plus **Start with an empty day** which keeps only waking up and the daily
  review. Turning a module off deletes its seeded activities, their reminders and disables its habit,
  so someone who never goes to the gym never sees a gym block.
* **Settings → Your copy of DAYFLOW** gathers the profile, My day & goals (wake-up, bedtime, study
  target, reading goal, workout days), habits, language, theme and reminders on one screen, and
  **Start fresh** wipes everything on the phone and returns to onboarding.
* Upgrading an existing install only adds the `profile` table: no reseed, no activity touched.
* **Habits you add yourself** (1.3.0): the habits screen has a `+` that opens an editor with both
  names, type (duration, quantity, or just done), target, both units, icon, colour and the weekdays
  it applies to. The same editor edits any habit, and deletes the ones the person created (key
  prefix `custom_`). Pause/resume and the today-only target override are unchanged. A new habit is a
  normal `habits` row, so it appears in the habits screen, the dashboard ring, analytics and the
  home-screen widgets without extra wiring; deleting it removes its `habit_logs` too.

## 5. Notifications

Reminders (wake-up, bedtime, study, habits, individual activities) are scheduled as real Android
alarms with `flutter_local_notifications`. The app materialises the next 14 days per reminder and
re-syncs on every launch, whenever a reminder is toggled, and from a background job:

* **Daily background re-sync.** A WorkManager periodic job (`dayflow-daily-refresh`, 24 h, first run
  about 20 minutes after install) rebuilds the schedule from the database, so the 14-day horizon is
  refilled even if the app is never opened. Flutter's notification boot receiver re-registers the
  alarms after a reboot.
* **Exact vs inexact.** Settings → "Exact reminders" shows whether the OS allows exact alarms and
  opens the system screen when it does not. With permission, reminders fire exactly; without it they
  are still scheduled, inexactly, and may drift a few minutes. Nothing is hidden from the user.
* **Mark done from the notification.** Activity reminders carry a `تم / Mark done` action that writes
  the completed log from a background isolate without opening the app.
* Notification permission is requested in onboarding and can be re-requested from Settings.

### 5.1 Home-screen widget

The widget is native (`RemoteViews`), fed by a JSON snapshot the Flutter side writes to
`FlutterSharedPreferences` under `flutter.dayflow_widget_json` (`WidgetBridge`). It shows the date,
the progress percentage and counts, a progress bar, and the next activity with its time.

* Two layouts: a 2x2 cell (`dayflow_widget_small`, used below 220dp width) and a wide 4x2
  (`dayflow_widget_wide`). The 2x2 hides the "what's next" label and drops font padding so nothing
  clips at the 110dp minimum.
* Two providers, because MagicOS (Honor) offers no resize handles for the 2x2 widget, which left the
  wide layout unreachable: `DayflowWidgetProvider` (2x2, `dayflow_widget_info.xml`, resizeMode
  horizontal|vertical) and `DayflowWidgetWideProvider` (4x2, `dayflow_widget_wide_info.xml`,
  targetCellWidth 4 / targetCellHeight 2, resizeMode horizontal), which always draws the wide layout
  (`WidgetUpdater.update(..., forceWide = true)`). Both are listed in the launcher's widget picker.
  `WidgetUpdater.updateAll` walks the ids of both components.
* Arabic lays the whole widget out RTL; the `done / total` counter is forced left-to-right with
  Unicode embedding characters (`\u202A ... \u202C`) so "3 / 8" never flips to "8 / 3".
* Never send `View.setTextDirection` through `RemoteViews`: it is not annotated
  `@RemotableViewMethod`, so the launcher throws while applying the actions and the widget shows
  "Couldn't add widget" (this was the 1.2.0 bug). `View.setLayoutDirection`, which the widget also
  uses, is annotated and is safe.
* The widget layouts must stay RemoteViews-safe: LinearLayout, TextView and ProgressBar only, system
  font families (`sans-serif`, `sans-serif-medium`) instead of `@font` resources, and an explicit
  framework ProgressBar style instead of `?android:attr/...`, which the launcher would resolve
  against its own theme.
* Refreshed when the day's data changes (every app state change pushes a new snapshot) and by an
  `AlarmManager` wake-up just after midnight, which rolls the date and next activity over.
* Tapping anywhere opens the app.
* Confirmed on hardware: an Honor 400 Pro (MagicOS on Android 15) adds and renders the 2x2 widget
  from the 1.2.1 build. The 4x2 layout is picked by width when the widget is resized.

## 6. Tests

```bash
flutter analyze      # no errors
flutter test         # 46 tests
```

* `test/dayflow_logic_test.dart` - dates, recurrence, progress maths, streaks, goal overrides.
* `test/app_boot_test.dart` - opens the real SQLite database, checks the seed (19 activities,
  5 habits, 6 subjects, 26 topics, 7 reminders), round-trips every module's writes, validates
  backup/restore (including rejecting junk), and runs onboarding through the store.
* `test/app_visual_test.dart` - renders every primary screen with the real fonts and compares
  against `test/goldens/*.png` (English and Arabic/RTL). Regenerate with
  `flutter test --update-goldens`. These goldens include the greeting and the next-activity card, so
  they are time-of-day dependent: regenerate them after a code change that alters a screen, and
  expect them to drift if the suite is run at a very different hour than they were generated.
* `test/profile_test.dart` - the profile row, the v3 -> v4 upgrade (activities kept), module filtering
  (no gym block without gym), start-empty, factory reset and the profile surviving a backup restore.
* `test/onboarding_steps_test.dart` - renders the profile and "what is in your day" onboarding steps.
* `test/widget_mock_test.dart` - renders the home-screen widget layouts (2x2 and 4x2, English and
  Arabic) at their real dp sizes with the real fonts. RemoteViews XML cannot be inflated in a Flutter
  test, so this is a faithful mock of the same layout, palette and type, used to check that nothing
  clips and that the Arabic direction is correct.

## 7. Known limitations

* Reminders no longer depend on the app being opened (daily WorkManager re-sync), but **OEM battery
  managers can still stop background work**. Xiaomi/MIUI, Samsung and Oppo/Realme phones kill
  background jobs aggressively; if reminders go quiet, the user has to exempt DAYFLOW from battery
  optimisation in the system settings. The app cannot do this for them, and it does not pretend to.
* The daily re-sync is a 24 h periodic job. If the OS defers it for days, the schedule can still run
  dry, though 14 days of slack makes that unlikely.
* The 2x2 widget is confirmed on hardware (Honor 400 Pro, MagicOS on Android 15, build 1.2.1). The
  4x2 provider added in 1.2.2 has not been placed on a launcher yet; its layout is verified by
  rendering it at its real size. On that launcher the 2x2 widget cannot be resized at all, which is
  why the wide layout is a separate provider rather than a resize state.
* The profile photo is copied into the app folder and shown through a circular mask; there is no
  in-app crop or zoom step, so a non-square photo is centre-cropped by the mask.
* Charts are drawn with custom painters; there is no export of analytics to CSV/PDF.
* The 30-day plan is a label on top of the editable topic roadmap, not a fixed curriculum.
* Backup files are written to the app's documents directory; sharing them off-device uses the
  system file picker / Android share sheet from a file manager.
* The APK was built in a headless Linux sandbox with no device or emulator (no KVM), so it was
  verified structurally (signature, manifest, both ABIs, AOT payload) and through the test suite,
  not by installing it on hardware.
* Language is chosen at onboarding and can be changed later; the seeded day and reminders are
  localised at onboarding time, while anything you type yourself stays exactly as typed.
