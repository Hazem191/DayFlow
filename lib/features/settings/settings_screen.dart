import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../core/config.dart';
import '../../core/models/models.dart';
import '../../core/db/day_templates.dart';
import '../../core/services/auto_backup.dart';
import '../../core/services/focus_alert.dart';
import '../../core/services/focus_service.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/background_sync.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/profile_photo.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';
import '../../app/l10n/strings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final store = ref.read(appStoreProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          _Section(title: s.yourCopy),
          SurfaceCard(
            child: Column(
              children: [
                Row(
                  children: [
                    ProfileAvatar(profile: state.profile, size: 54, ring: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.hasProfileName ? state.profileName : s.yourName,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.hasProfileName ? s.profileIntro : s.yourNameHint,
                            style: TextStyle(fontSize: 11.5, height: 1.35, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _editProfileSheet(context, ref, s, state),
                      child: Text(s.editProfile, style: const TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
                Divider(color: c.border, height: 22),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.today_rounded, size: 20, color: c.textMuted),
                  title: Text(s.myDayGoals, style: const TextStyle(fontSize: 14)),
                  subtitle: Text(s.myDayGoalsDesc, style: const TextStyle(fontSize: 11.5, height: 1.3)),
                  trailing: Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
                  onTap: () => _editDayGoalsSheet(context, ref, s, state),
                ),
                Divider(color: c.border, height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.track_changes_rounded, size: 20, color: c.textMuted),
                  title: Text(s.habits, style: const TextStyle(fontSize: 14)),
                  subtitle: Text(
                    s.isArabic ? 'اختر ما تتابعه وعدّل أهدافه' : 'Pick what you track and adjust each target',
                    style: const TextStyle(fontSize: 11.5, height: 1.3),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
                  onTap: () => context.push('/habits'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.language),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'en',
                  groupValue: state.isArabic ? 'ar' : 'en',
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.english, style: const TextStyle(fontSize: 14)),
                  onChanged: (v) => store.setSetting('locale', v!),
                ),
                Divider(color: c.border, height: 1),
                RadioListTile<String>(
                  value: 'ar',
                  groupValue: state.isArabic ? 'ar' : 'en',
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.arabic, style: const TextStyle(fontSize: 14)),
                  onChanged: (v) => store.setSetting('locale', v!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.theme),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (final entry in [['dark', s.dark], ['light', s.light], ['system', s.system]])
                  Column(
                    children: [
                      RadioListTile<String>(
                        value: entry[0],
                        groupValue: state.settings['theme'] ?? 'dark',
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry[1], style: const TextStyle(fontSize: 14)),
                        onChanged: (v) => store.setSetting('theme', v!),
                      ),
                      if (entry[0] != 'system') Divider(color: c.border, height: 1),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.notifications),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: state.notificationsOn,
                  title: Text(s.enableNotifications, style: const TextStyle(fontSize: 14)),
                  subtitle: Text(s.notificationsDesc, style: const TextStyle(fontSize: 11.5)),
                  onChanged: (v) async {
                    if (v) {
                      final granted = await NotificationService.instance.requestPermission();
                      if (!granted) {
                        if (context.mounted) showSnack(context, s.notificationPermissionDenied, error: true);
                        return;
                      }
                    }
                    await store.setSetting('notifications', v ? '1' : '0');
                  },
                ),
                Divider(color: c.border, height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: focusSoundEnabled(state.settings),
                  onChanged: (v) => store.setSetting(focusSoundSettingKey, v ? '1' : '0'),
                  title: Text(s.focusSoundTitle, style: const TextStyle(fontSize: 13.5)),
                  subtitle: Text(s.focusSoundBody, style: const TextStyle(fontSize: 11.5)),
                ),
                Divider(color: c.border, height: 1),
                _ExactAlarmTile(arabic: s.isArabic),
                Divider(color: c.border, height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.sync_rounded, size: 20, color: c.textMuted),
                  title: Text(s.isArabic ? 'تحديث التذكيرات الآن' : 'Refresh reminders now', style: const TextStyle(fontSize: 13.5)),
                  subtitle: Text(
                    s.isArabic ? 'يعيد جدولة الأيام القادمة فوراً' : 'Re-arms the coming days immediately',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  onTap: () async {
                    await refreshRemindersNow();
                    if (context.mounted) {
                      showSnack(context, s.isArabic ? 'تم تحديث التذكيرات' : 'Reminders refreshed');
                    }
                  },
                ),
                for (final r in state.reminders)
                  Column(
                    children: [
                      Divider(color: c.border, height: 1),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: r.enabled,
                        title: Text(r.title, style: const TextStyle(fontSize: 13.5)),
                        subtitle: Text(timeLabel(r.timeMin, arabic: s.isArabic), style: const TextStyle(fontSize: 11.5)),
                        onChanged: (v) => store.updateReminder(Reminder(
                          id: r.id,
                          kind: r.kind,
                          title: r.title,
                          timeMin: r.timeMin,
                          weekdays: r.weekdays,
                          enabled: v,
                        )),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.soundTestTitle),
          const _SoundTestTile(),
          _Section(title: s.dayTemplate),
          const _TemplatePicker(),
          _Section(title: s.dailyProgress),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: state.countBreaks,
              title: Text(s.isArabic ? 'احتساب فترات الراحة' : 'Count breaks in progress', style: const TextStyle(fontSize: 14)),
              onChanged: (v) => store.setSetting('count_breaks', v ? '1' : '0'),
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.backupRestore),
          _AutoBackupTile(state: state),
          const SizedBox(height: 10),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.upload_file_rounded, size: 20, color: c.textMuted),
                  title: Text(s.exportData, style: const TextStyle(fontSize: 14)),
                  subtitle: Text(s.isArabic ? 'ملف JSON في مجلد المستندات' : 'JSON file in the app documents folder', style: const TextStyle(fontSize: 11)),
                  onTap: () async {
                    try {
                      final file = await BackupService(ref.read(repositoryProvider)).exportToFile();
                      if (context.mounted) showSnack(context, '${s.exportDone}: $file');
                    } catch (e) {
                      if (context.mounted) showSnack(context, '${s.error}: $e', error: true);
                    }
                  },
                ),
                Divider(color: c.border, height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.download_rounded, size: 20, color: c.textMuted),
                  title: Text(s.importData, style: const TextStyle(fontSize: 14)),
                  onTap: () async {
                    final ok = await confirmDialog(
                      context,
                      title: s.importData,
                      message: s.importConfirm,
                      confirmLabel: s.importData,
                    );
                    if (!ok) return;
                    try {
                      final raw = await BackupService(ref.read(repositoryProvider)).pickBackupContents();
                      if (raw == null) return;
                      await BackupService(ref.read(repositoryProvider)).importFromString(raw);
                      await store.reload();
                      if (context.mounted) showSnack(context, s.importDone);
                    } catch (_) {
                      if (context.mounted) showSnack(context, s.importInvalid, error: true);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.about),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.aboutBody, style: const TextStyle(fontSize: 12.5, height: 1.5)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('${s.version} $kAppVersion', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                    const Spacer(),
                    Text('Offline · SQLite', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(title: s.dangerZone),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.auto_delete_rounded, size: 20, color: c.danger),
                  title: Text(s.startFresh, style: TextStyle(fontSize: 14, color: c.danger)),
                  subtitle: Text(s.startFreshDesc, style: const TextStyle(fontSize: 11.5, height: 1.3)),
                  onTap: () async {
                    final ok = await confirmDialog(context, title: s.startFresh, message: s.startFreshConfirm, confirmLabel: s.startFresh);
                    if (!ok) return;
                    await store.startFresh();
                    if (context.mounted) showSnack(context, s.startFreshDesc);
                  },
                ),
                Divider(color: c.border, height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.refresh_rounded, size: 20, color: c.textMuted),
                  title: Text(s.resetOnboarding, style: const TextStyle(fontSize: 14)),
                  onTap: () async {
                    final ok = await confirmDialog(context, title: s.resetOnboarding, message: s.confirmDelete, confirmLabel: s.continueLabel);
                    if (ok) await store.rerunOnboarding();
                  },
                ),
                Divider(color: c.border, height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.cleaning_services_rounded, size: 20, color: c.danger),
                  title: Text(s.clearToday, style: TextStyle(fontSize: 14, color: c.danger)),
                  onTap: () async {
                    final ok = await confirmDialog(context, title: s.clearToday, message: s.confirmDelete, confirmLabel: s.delete);
                    if (ok) await store.clearTodayLogs();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/review'),
                  icon: const Icon(Icons.nightlight_round, size: 17),
                  label: Text(s.dailyReview, style: const TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/tasks'),
                  icon: const Icon(Icons.checklist_rounded, size: 17),
                  label: Text(s.tasks, style: const TextStyle(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4, left: 2),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: context.c.textMuted),
      ),
    );
  }
}


/// Android 12+ can block exact alarms. This shows the real state and offers the
/// system prompt, instead of failing silently.
class _ExactAlarmTile extends StatefulWidget {
  const _ExactAlarmTile({required this.arabic});

  final bool arabic;

  @override
  State<_ExactAlarmTile> createState() => _ExactAlarmTileState();
}

class _ExactAlarmTileState extends State<_ExactAlarmTile> {
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    await NotificationService.instance.refreshPermission();
    if (mounted) {
      setState(() => _allowed = NotificationService.instance.exactAlarmsAllowed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final a = widget.arabic;
    final allowed = _allowed;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        allowed == true ? Icons.alarm_on_rounded : Icons.alarm_rounded,
        size: 20,
        color: allowed == true ? c.success : c.warning,
      ),
      title: Text(
        a ? 'تذكيرات في الوقت المحدد' : 'On-time reminders',
        style: const TextStyle(fontSize: 13.5),
      ),
      subtitle: Text(
        allowed == null
            ? (a ? 'جارٍ التحقق…' : 'Checking…')
            : allowed
                ? (a ? 'مسموح: التذكيرات تصل في وقتها بالضبط' : 'Allowed: reminders arrive at the exact minute')
                : (a
                    ? 'غير مسموح: قد تتأخر التذكيرات بعض الدقائق. اضغط للسماح.'
                    : 'Not allowed: reminders can arrive a few minutes late. Tap to allow.'),
        style: const TextStyle(fontSize: 11.5, height: 1.35),
      ),
      trailing: allowed == true
          ? null
          : TextButton(
              onPressed: () async {
                await NotificationService.instance.requestExactAlarms();
                await _check();
              },
              child: Text(a ? 'سماح' : 'Allow'),
            ),
    );
  }
}

/// Edits the local profile: a name plus an optional photo from the gallery.
Future<void> _editProfileSheet(BuildContext context, WidgetRef ref, S s, AppState state) async {
  final nameCtrl = TextEditingController(text: state.profileName);
  String? photoName = state.profile.photoName;
  String? photoPath = state.profile.photoPath;
  await showAppSheet<void>(
    context,
    StatefulBuilder(
      builder: (ctx, setSheet) {
        final c = ctx.c;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.editProfile, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: [
                    ProfileAvatar(
                      profile: Profile(name: nameCtrl.text, photoName: photoName, photoPath: photoPath),
                      size: 92,
                      ring: true,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: () async {
                            final picked = await ProfilePhoto.pick();
                            if (picked == null) return;
                            final path = await ProfilePhoto.pathFor(picked);
                            setSheet(() {
                              photoName = picked;
                              photoPath = path;
                            });
                          },
                          icon: const Icon(Icons.photo_camera_rounded, size: 18),
                          label: Text(photoName == null ? s.addPhoto : s.changePhoto),
                        ),
                        if (photoName != null)
                          TextButton(
                            onPressed: () async {
                              await ProfilePhoto.clear();
                              setSheet(() {
                                photoName = null;
                                photoPath = null;
                              });
                            },
                            child: Text(s.removePhoto, style: TextStyle(fontSize: 12, color: c.textMuted)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              LabeledField(
                label: s.yourName,
                child: TextField(
                  controller: nameCtrl,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(hintText: s.yourNameHint),
                  onChanged: (_) => setSheet(() {}),
                ),
              ),
              const SizedBox(height: 8),
              Text(s.photoOptional, style: TextStyle(fontSize: 11.5, height: 1.45, color: c.textMuted)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    await ref.read(appStoreProvider.notifier).saveProfile(
                          name: nameCtrl.text,
                          photoName: photoName,
                          clearPhoto: photoName == null,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (context.mounted) showSnack(context, s.profileSaved);
                  },
                  child: Text(s.save),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  nameCtrl.dispose();
}

/// Wake-up, bedtime, study target, reading goal and workout days in one place.
Future<void> _editDayGoalsSheet(BuildContext context, WidgetRef ref, S s, AppState state) async {
  var wake = state.wakeMin;
  var bed = state.bedMin;
  var studyHours = (state.studyTargetMin / 60).clamp(1, 8).toDouble();
  var readingGoal = state.readingGoal;
  final gymDays = {...state.gymDays};
  final store = ref.read(appStoreProvider.notifier);

  await showAppSheet<void>(
    context,
    StatefulBuilder(
      builder: (ctx, setSheet) {
        final c = ctx.c;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.myDayGoals, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            LabeledField(
              label: s.wakeUpTime,
              child: TimeField(minutes: wake, arabic: s.isArabic, onChanged: (v) => setSheet(() => wake = v)),
            ),
            LabeledField(
              label: s.bedtimeTime,
              child: TimeField(minutes: bed, arabic: s.isArabic, onChanged: (v) => setSheet(() => bed = v)),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: Text(s.studyTargetHours, style: const TextStyle(fontSize: 13.5))),
                Text('${studyHours.toStringAsFixed(0)} h', style: TextStyle(fontWeight: FontWeight.w700, color: c.primary)),
              ],
            ),
            Slider(
              value: studyHours,
              min: 1,
              max: 8,
              divisions: 7,
              onChanged: (v) => setSheet(() => studyHours = v),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(s.readingGoal, style: const TextStyle(fontSize: 13.5))),
                IconButton(
                  onPressed: () => setSheet(() => readingGoal = (readingGoal - 5).clamp(5, 200)),
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                ),
                Text('$readingGoal', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                IconButton(
                  onPressed: () => setSheet(() => readingGoal = (readingGoal + 5).clamp(5, 200)),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(s.chooseGymDays, style: const TextStyle(fontSize: 13.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(7, (i) {
                final day = i + 1;
                final on = gymDays.contains(day);
                return GestureDetector(
                  onTap: () => setSheet(() {
                    if (on) {
                      gymDays.remove(day);
                    } else {
                      gymDays.add(day);
                    }
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: on ? c.primary : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      s.weekdayShort[i],
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? Colors.white : c.textPrimary),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await store.setSetting('wake_min', wake.toString());
                  await store.setSetting('bed_min', bed.toString());
                  await store.setSetting('study_target_min', (studyHours * 60).round().toString());
                  await store.setSetting('reading_goal', readingGoal.toString());
                  await store.setSetting('gym_days', (gymDays.toList()..sort()).join(','));
                  await refreshRemindersNow();
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) showSnack(context, s.profileSaved);
                },
                child: Text(s.save),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// The automatic backup: when it last ran, where the file lands, and a manual
/// "back up now" that does the same thing on demand.
class _AutoBackupTile extends ConsumerStatefulWidget {
  const _AutoBackupTile({required this.state});

  final AppState state;

  @override
  ConsumerState<_AutoBackupTile> createState() => _AutoBackupTileState();
}

class _AutoBackupTileState extends ConsumerState<_AutoBackupTile> {
  bool _busy = false;

  String _when(S s, String? iso) {
    final t = DateTime.tryParse(iso ?? '');
    if (t == null) return s.autoBackupNever;
    final local = t.toLocal();
    final two = (int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}  ${two(local.hour)}:${two(local.minute)}';
  }

  Future<void> _run() async {
    final s = ref.read(stringsProvider);
    setState(() => _busy = true);
    final result = await AutoBackup(ref.read(repositoryProvider)).runIfDue(force: true);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, result == null ? s.autoBackupFailed : s.autoBackupDone, error: result == null);
    if (result != null) await ref.read(appStoreProvider.notifier).reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final last = widget.state.settings[AutoBackup.lastRunKey];
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_done_rounded, size: 20, color: c.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.autoBackupTitle,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              TextButton(
                onPressed: _busy ? null : _run,
                child: Text(s.autoBackupNow, style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            s.autoBackupLast(_when(s, last)),
            style: TextStyle(fontSize: 12, color: c.textPrimary.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 4),
          Text(
            s.autoBackupWhere,
            style: TextStyle(fontSize: 11.5, height: 1.45, color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Ready-made days. Replacing is deliberate: it asks first, and says how many
/// blocks go and how many arrive.
class _TemplatePicker extends ConsumerWidget {
  const _TemplatePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    final current = state?.settings['day_template'] ?? 'balanced';

    return SurfaceCard(
      child: Column(
        children: [
          for (final t in dayTemplates)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _apply(context, ref, s, t),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      t.key == current ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      size: 18,
                      color: t.key == current ? c.primary : c.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name(s.isArabic), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(t.note(s.isArabic), style: TextStyle(fontSize: 11.5, height: 1.4, color: c.textMuted)),
                        ],
                      ),
                    ),
                    Text(
                      s.isArabic ? '${t.blocks.length} بلوك' : '${t.blocks.length} blocks',
                      style: TextStyle(fontSize: 11, color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _apply(BuildContext context, WidgetRef ref, S s, DayTemplate t) async {
    final state = ref.read(appStoreProvider).valueOrNull;
    if (state == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isArabic ? 'تبديل قالب اليوم؟' : 'Switch the day template?'),
        content: Text(
          s.isArabic
              ? 'سيُستبدل يومك الحالي (${state.activities.length} بلوك) بـ«${t.nameAr}» (${t.blocks.length} بلوك). سجل الجلسات السابقة يبقى كما هو.'
              : 'Your current day (${state.activities.length} blocks) is replaced with “${t.nameEn}” (${t.blocks.length} blocks). Past session history stays.',
          style: const TextStyle(height: 1.6),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(s.confirm)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(appStoreProvider.notifier).mutate((repo) async {
      for (final a in state.activities) {
        await repo.deleteActivity(a.id);
      }
      var order = 0;
      for (final b in t.blocks) {
        await repo.insertActivity(Activity(
          id: 0,
          title: templateTitle(b, s.isArabic),
          description: templateDescription(b, s.isArabic),
          category: b.category,
          startMin: b.startMin,
          durationMin: b.durationMin,
          isFixed: b.fixed,
          sortOrder: order++,
          createdDate: dateKey(DateTime.now()),
        ));
      }
      await repo.setSetting('day_template', t.key);
    });
  }
}

/// One button, two paths: a real notification on the alarm channel, and the
/// alarm sound played directly. His next report then says which path failed.
class _SoundTestTile extends ConsumerStatefulWidget {
  const _SoundTestTile();

  @override
  ConsumerState<_SoundTestTile> createState() => _SoundTestTileState();
}

class _SoundTestTileState extends ConsumerState<_SoundTestTile> {
  bool _busy = false;

  Future<void> _run() async {
    final s = ref.read(stringsProvider);
    setState(() => _busy = true);
    final settings = ref.read(appStoreProvider).valueOrNull?.settings ?? const <String, String>{};
    final soundOn = (settings['focus_sound'] ?? '1') == '1';
    final notified = await NotificationService.instance.showFocusSoundTest(sound: soundOn);
    final played = await FocusService.playAlarmSound();
    final info = await FocusService.channelInfo();
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, notified || played ? s.soundTestDone : s.soundTestFailed, error: !(notified || played));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.soundTestTitle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${s.soundTestButton}: ${notified ? '✓' : '✗'}   ${s.soundTestButton} (2): ${played ? '✓' : '✗'}',
                style: const TextStyle(fontSize: 12.5, height: 1.6)),
            const SizedBox(height: 10),
            for (final e in (info ?? const <String, Object?>{}).entries)
              Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 11.5, height: 1.5)),
            if (info == null)
              const Text('channelInfo: unavailable', style: TextStyle(fontSize: 11.5)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.save)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.soundTestDesc, style: TextStyle(fontSize: 11.5, height: 1.5, color: c.textMuted)),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              onPressed: _busy ? null : _run,
              icon: const Icon(Icons.volume_up_rounded, size: 18),
              label: Text(s.soundTestButton, style: const TextStyle(fontSize: 12.5)),
            ),
          ),
        ],
      ),
    );
  }
}
