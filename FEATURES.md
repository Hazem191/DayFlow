# DAYFLOW — implemented features

## Onboarding & personalisation
- 7-step onboarding: language (EN/AR), theme (dark/light/system), wake-up and bedtime,
  daily study target, workout days, which habits to track, notifications.
- Every choice is editable afterwards; onboarding can be re-run from Settings.
- First run seeds a complete, realistic day (19 activities), 5 habits, 6 study subjects with 26
  topics, 7 reminders. Nothing is locked: activities, habits, subjects, topics, categories are all
  editable or deletable.

## Profile and personal onboarding (v1.2)
- Local profile: name plus optional photo from the gallery, shown as a circular avatar, initials when
  there is no photo. Device-only, included in backup and restore.
- The name appears in the dashboard greeting, the daily review header and the analytics header.
- Onboarding asks what is in your day (Quran, lectures, gym, study, reading, work, sleep) with one
  switch each, plus "Start with an empty day"; the seeded day contains only what was chosen.
- Settings gathers profile, day and goals, habits, language, theme and reminders, with Start fresh.

## Home dashboard
- Greeting by time of day, full localised date, rotating motivational line, daily progress ring.
- **WHAT'S NEXT?** card: next incomplete activity with time, duration, category, description, a live
  elapsed timer when a session is running, and Start / Complete / Skip / Reschedule actions.
- Today's overview list with status dots; tap a row to toggle completion.
- Quick actions: add task, study session, Quran, lecture, gym, reading.
- Evening prompt to open the daily review (hidden once reviewed).

## My Day (timeline)
- Vertical timeline from wake-up to bedtime with time rail, durations and status.
- Add / edit / delete activities; per-activity sheet with title, description, category, start,
  duration, recurrence (daily / weekdays / weekends / once with date), priority, reminder offset,
  fixed-vs-flexible, enabled toggle, notes.
- Drag-and-drop reordering (re-packs the day's times).
- Conflict detection banner for overlapping blocks; nothing is changed silently.
- **Recover schedule**: packs remaining flexible activities forward from now, keeps fixed ones as
  anchors, shows a before/after preview, applies only on confirmation.

## Home-screen widget (v1.1)
- Native RemoteViews widget in two sizes: 2x2 (compact) and wide 4x2, chosen by the launcher's cell width.
- Shows the date, the daily progress percentage with done/total counts, a progress bar, and the next
  activity with its time (the 2x2 keeps the time on its own line under the title).
- Arabic lays the widget out RTL with the app's Plex Arabic font; the counter stays left-to-right.
- Updates on every change to the day's data and rolls over just after midnight; tapping opens the app.

## Reminders that survive (v1.1)
- Daily WorkManager re-sync refills the 14-day notification horizon without the app being opened,
  and the boot receiver re-registers alarms after a restart.
- Exact alarms where the OS allows them, with a Settings tile that shows the state and opens the
  system permission screen; inexact fallback otherwise.
- "Mark done" action on activity notifications writes the log from a background isolate.

## Habits
- Five seeded habits with different measurement types: Quran (1 Juz), lectures (90 min), gym
  (60 min on chosen days), technical study (240 min), reading (20 pages).
- Partial progress everywhere (no binary checkboxes): quick ± steps, "complete" shortcut, exact
  value entry; per-day goal override that never rewrites history.
- Streaks (rest-day aware), weekly and monthly completion, 35-day heatmap, pause/resume per habit.

## Study
- Subjects (C#, ASP.NET Core, SQL Server, EF Core, Software Engineering, WorkFlow) with editable
  topics and six learning levels: not started → studied → understood → can explain → practiced →
  mastered.
- Focus timer with pause/resume/finish; session record with objectives, concepts understood,
  concepts you can explain, exercises, weak points, open questions and next action.
- Subject progress, total hours, mastered and revision counts, 30-day plan position, revision flags.

## Quran, lectures, gym, reading, sleep
- **Quran**: Juz stepper (0.25 increments), start/end time, notes, completion, monthly consistency
  heatmap, weekly count and streak.
- **Lectures**: live session timer with title, pause/resume/finish, 90-minute daily target, weekly
  total, session history with delete.
- **Gym**: workout type (push/pull/legs/full body/cardio), live timer, 60-minute target, weekly
  consistency vs configured workout days, rest-day notice, history.
- **Reading**: books (title, author, pages, current page, status), daily logging of pages and
  minutes, progress bar, pages-today vs goal, finished books, streak via the reading habit.
- **Sleep**: bedtime and wake-up entry, computed duration, 7-day history, average.

## Daily review & analytics
- Daily review: 1–5 productivity rating plus five prompts, a deterministic summary of the day
  (planned vs completed, study, Quran, lectures, gym, reading, tasks); skippable.
- Progress section with daily / weekly / monthly views: completion ring, 7-day completion bars,
  planned vs actual time, study hours, Quran days, lecture minutes, gym sessions, pages read,
  30-day habit heatmaps, and plain-language insights (no shaming copy).

## Tasks, settings, data
- Personal task list with quick add, complete and delete.
- Settings: language, theme, notification master switch, per-reminder toggles with times, whether
  breaks count toward daily progress, backup/restore, re-run onboarding, clear today's logs.
- Backup: validated JSON export and transactional import.

## Platform quality
- Arabic and English with full RTL layout, Arabic date formatting and an Arabic-capable typeface
  (IBM Plex Sans Arabic) used for both scripts.
- Dark and light Material 3 themes, deep-navy dark default, soft violet primary, muted accents.
- Local notifications with permission handling and inexact fallback.
- Offline-first SQLite persistence with schema versioning and migrations (v1 → v2 → v3 → v4 included).
- Empty states, input validation, confirmation dialogs before deletion, timers that survive tab
  switches, and no placeholder screens or fake data.
