import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/profile_photo.dart';
import '../../app/l10n/strings.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  String _locale = 'en';
  String _theme = 'dark';
  int _wake = 300;
  int _bed = 1320;
  double _studyHours = 4;
  final Set<int> _gymDays = {1, 3, 5, 6};
  final Map<int, bool> _habitEnabled = {};
  bool _notifications = true;
  bool _seeded = false;
  bool _localeSeeded = false;

  final _nameController = TextEditingController();
  String? _photoName;
  String? _photoPath;
  bool _startEmpty = false;
  final Set<String> _modules = {'quran', 'lecture', 'gym', 'study', 'reading', 'work', 'sleep'};

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    final state = store.valueOrNull;
    final s = ref.watch(stringsProvider);
    final c = context.c;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!_localeSeeded) {
      _locale = state.isArabic ? 'ar' : 'en';
      _theme = state.settings['theme'] ?? 'dark';
      _wake = state.wakeMin;
      _bed = state.bedMin;
      _studyHours = (state.studyTargetMin / 60).clamp(1, 8).toDouble();
      _gymDays
        ..clear()
        ..addAll(state.gymDays);
      _notifications = state.notificationsOn;
      _localeSeeded = true;
    }
    if (!_seeded) {
      for (final h in state.habits) {
        _habitEnabled.putIfAbsent(h.id, () => true);
      }
      _seeded = true;
    }

    final pages = <Widget>[
      _welcome(s, c),
      _profilePage(s, c),
      _language(s, c),
      _themePage(s, c),
      _dayTimes(s, c),
      _goals(s, c, state),
      _modulesPage(s, c),
      _habits(s, c, state),
      _notificationsPage(s, c),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Text('DAYFLOW', style: TextStyle(fontSize: 12, letterSpacing: 3, fontWeight: FontWeight.w700, color: c.textMuted)),
                  const Spacer(),
                  if (_page < pages.length - 1)
                    TextButton(onPressed: () => _controller.jumpToPage(pages.length - 1), child: Text(s.skipOnboarding)),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: pages,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(pages.length, (i) {
                      final active = i == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: active ? 20 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? c.primary : c.border,
                          borderRadius: BorderRadius.circular(100),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (_page > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _controller.previousPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut),
                            child: Text(s.back),
                          ),
                        ),
                      if (_page > 0) const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () async {
                            if (_page == pages.length - 1) {
                              await _finish();
                            } else {
                              _controller.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
                            }
                          },
                          child: Text(_page == pages.length - 1 ? s.getStarted : s.continueLabel),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageShell(String title, String subtitle, List<Widget> children) {
    final c = context.c;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
      children: [
        Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.6, height: 1.25)),
        const SizedBox(height: 8),
        Text(subtitle, style: TextStyle(fontSize: 13.5, height: 1.5, color: c.textMuted)),
        const SizedBox(height: 26),
        ...children,
      ],
    );
  }

  Widget _welcome(S s, AppPalette c) => ListView(
        padding: const EdgeInsets.fromLTRB(22, 40, 22, 24),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(colors: [c.primary, c.primary.withValues(alpha: 0.55)]),
              ),
              child: const Icon(Icons.wb_twilight_rounded, color: Colors.white, size: 44),
            ),
          ),
          const SizedBox(height: 30),
          Text(s.onbWelcome, textAlign: TextAlign.center, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
          const SizedBox(height: 12),
          Text(s.onbIntro, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.55, color: c.textMuted)),
          const SizedBox(height: 30),
          SurfaceCard(
            child: Column(
              children: [
                for (final row in [
                  [Icons.menu_book_rounded, s.catStudy, s.studyTarget],
                  [Icons.mosque_rounded, s.catQuran, s.juzTarget],
                  [Icons.headphones_rounded, s.catLecture, s.lectureTarget],
                  [Icons.fitness_center_rounded, s.catGym, s.gymTarget],
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Icon(row[0] as IconData, size: 18, color: c.primary),
                        const SizedBox(width: 12),
                        Expanded(child: Text(row[1] as String, style: const TextStyle(fontSize: 14))),
                        Text(row[2] as String, style: TextStyle(fontSize: 11, color: c.textMuted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );

  Widget _profilePage(S s, AppPalette c) {
    final preview = Profile(name: _nameController.text, photoName: _photoName, photoPath: _photoPath);
    return _pageShell(
      s.profileSection,
      s.profileIntro,
      [
        Center(
          child: Column(
            children: [
              ProfileAvatar(profile: preview, size: 96, ring: true),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () async {
                  final name = await ProfilePhoto.pick();
                  if (name == null) return;
                  final path = await ProfilePhoto.pathFor(name);
                  setState(() {
                    _photoName = name;
                    _photoPath = path;
                  });
                },
                icon: const Icon(Icons.photo_camera_rounded, size: 18),
                label: Text(_photoName == null ? s.addPhoto : s.changePhoto),
              ),
              if (_photoName != null)
                TextButton(
                  onPressed: () async {
                    await ProfilePhoto.clear();
                    setState(() {
                      _photoName = null;
                      _photoPath = null;
                    });
                  },
                  child: Text(s.removePhoto, style: TextStyle(fontSize: 12, color: c.textMuted)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LabeledField(
          label: s.yourName,
          child: TextField(
            controller: _nameController,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(hintText: s.yourNameHint),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 10),
        Text(s.photoOptional, style: TextStyle(fontSize: 12, height: 1.5, color: c.textMuted)),
      ],
    );
  }

  List<List<String>> _moduleRows(S s) => [
        ['quran', s.catQuran],
        ['lecture', s.catLecture],
        ['gym', s.catGym],
        ['study', s.catStudy],
        ['reading', s.catReading],
        ['work', s.moduleWork],
        ['sleep', s.moduleSleep],
      ];

  Widget _modulesPage(S s, AppPalette c) => _pageShell(
        s.whatInYourDay,
        s.whatInYourDayDesc,
        [
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _startEmpty,
              onChanged: (v) => setState(() => _startEmpty = v),
              title: Text(s.startEmpty, style: const TextStyle(fontSize: 14)),
              subtitle: Text(s.startEmptyDesc, style: TextStyle(fontSize: 11.5, color: c.textMuted)),
            ),
          ),
          const SizedBox(height: 14),
          for (final row in _moduleRows(s))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: !_startEmpty && _modules.contains(row[0]),
                  onChanged: _startEmpty
                      ? null
                      : (v) => setState(() {
                            if (v) {
                              _modules.add(row[0]);
                            } else {
                              _modules.remove(row[0]);
                            }
                          }),
                  title: Text(row[1], style: const TextStyle(fontSize: 14)),
                ),
              ),
            ),
          const SizedBox(height: 6),
          Text(s.modulesHint, style: TextStyle(fontSize: 12, height: 1.5, color: c.textMuted)),
        ],
      );

  Widget _language(S s, AppPalette c) => _pageShell(
        s.onbLanguage,
        s.isArabic ? 'يمكنك تغييرها في أي وقت من الإعدادات.' : 'You can change this any time in settings.',
        [
          _ChoiceTile(
            title: 'English',
            subtitle: 'LTR · English',
            selected: _locale == 'en',
            onTap: () => setState(() => _locale = 'en'),
          ),
          const SizedBox(height: 10),
          _ChoiceTile(
            title: 'العربية',
            subtitle: 'RTL · عربي',
            selected: _locale == 'ar',
            onTap: () => setState(() => _locale = 'ar'),
          ),
        ],
      );

  Widget _themePage(S s, AppPalette c) => _pageShell(
        s.onbTheme,
        s.isArabic ? 'المظهر الداكن هو الافتراضي.' : 'The dark theme is the default.',
        [
          _ChoiceTile(title: s.dark, subtitle: 'DAYFLOW signature', selected: _theme == 'dark', onTap: () => setState(() => _theme = 'dark')),
          const SizedBox(height: 10),
          _ChoiceTile(title: s.light, subtitle: 'Daylight', selected: _theme == 'light', onTap: () => setState(() => _theme = 'light')),
          const SizedBox(height: 10),
          _ChoiceTile(title: s.system, subtitle: 'Follow Android', selected: _theme == 'system', onTap: () => setState(() => _theme = 'system')),
        ],
      );

  Widget _dayTimes(S s, AppPalette c) => _pageShell(
        s.onbDay,
        s.isArabic ? 'نستخدم هذا لبناء جدولك اليومي.' : 'This shapes the daily timeline.',
        [
          LabeledField(
            label: s.wakeUpTime,
            child: TimeField(minutes: _wake, arabic: s.isArabic, onChanged: (v) => setState(() => _wake = v)),
          ),
          LabeledField(
            label: s.bedtimeTime,
            child: TimeField(minutes: _bed, arabic: s.isArabic, onChanged: (v) => setState(() => _bed = v)),
          ),
        ],
      );

  Widget _goals(S s, AppPalette c, AppState state) => _pageShell(
        s.onbGoals,
        s.isArabic ? 'يمكنك تعديل كل هدف لاحقاً.' : 'Every goal stays editable.',
        [
          Row(
            children: [
              Text(s.studyTargetHours, style: const TextStyle(fontSize: 13.5)),
              const Spacer(),
              Text('${_studyHours.toStringAsFixed(0)} h', style: TextStyle(fontWeight: FontWeight.w700, color: c.primary)),
            ],
          ),
          Slider(
            value: _studyHours,
            min: 1,
            max: 8,
            divisions: 7,
            onChanged: (v) => setState(() => _studyHours = v),
          ),
          const SizedBox(height: 12),
          Text(s.chooseGymDays, style: const TextStyle(fontSize: 13.5)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(7, (i) {
              final day = i + 1;
              final selected = _gymDays.contains(day);
              return GestureDetector(
                onTap: () => setState(() {
                  if (selected) {
                    _gymDays.remove(day);
                  } else {
                    _gymDays.add(day);
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? c.primary : c.surfaceAlt,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    s.weekdayShort[i],
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? Colors.white : c.textPrimary),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Text(
            s.isArabic ? 'الجدول الافتراضي يتضمن دراسة، قرآن، جيم، قراءة ومحاضرات — ويمكنك تعديله بالكامل.' : 'Your default day includes study, Quran, gym, reading and lectures. All of it is editable.',
            style: TextStyle(fontSize: 12, color: c.textMuted, height: 1.5),
          ),
        ],
      );

  Widget _habits(S s, AppPalette c, AppState state) => _pageShell(
        s.onbHabits,
        s.isArabic ? 'اختر ما تريد متابعته من البداية.' : 'Pick what you want to track from day one.',
        [
          for (final h in state.habits)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SurfaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _habitEnabled[h.id] ?? true,
                  onChanged: (v) => setState(() => _habitEnabled[h.id] = v),
                  title: Text(h.name(s.isArabic), style: const TextStyle(fontSize: 14)),
                  subtitle: Text(
                    '${h.target.toStringAsFixed(0)} ${h.unit(s.isArabic)}',
                    style: TextStyle(fontSize: 11.5, color: c.textMuted),
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _notificationsPage(S s, AppPalette c) => _pageShell(
        s.onbNotifications,
        s.isArabic ? 'تذكيرات هادئة للأنشطة والعادات والنوم.' : 'Calm reminders for activities, habits and sleep.',
        [
          SurfaceCard(
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _notifications,
              onChanged: (v) => setState(() => _notifications = v),
              title: Text(s.enableNotifications, style: const TextStyle(fontSize: 14)),
              subtitle: Text(s.notificationsDesc, style: TextStyle(fontSize: 11.5, color: c.textMuted)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.isArabic ? 'يمكنك تعطيل أي تذكير من الإعدادات.' : 'You can disable any reminder from settings.',
            style: TextStyle(fontSize: 12, color: c.textMuted, height: 1.5),
          ),
        ],
      );

  Future<void> _finish() async {
    if (_notifications) {
      await NotificationService.instance.requestPermission();
    }
    await ref.read(appStoreProvider.notifier).completeOnboarding(
          locale: _locale,
          theme: _theme,
          wakeMin: _wake,
          bedMin: _bed,
          studyTargetMin: (_studyHours * 60).round(),
          gymDays: _gymDays,
          habitEnabled: _habitEnabled,
          notifications: _notifications,
          name: _nameController.text,
          photoName: _photoName,
          modules: _modules,
          startEmpty: _startEmpty,
        );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.title, required this.subtitle, required this.selected, required this.onTap});

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? c.primary.withValues(alpha: 0.12) : c.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              size: 19,
              color: selected ? c.primary : c.border,
            ),
          ],
        ),
      ),
    );
  }
}
