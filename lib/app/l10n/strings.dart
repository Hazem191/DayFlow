import 'package:flutter/material.dart';

/// Bilingual strings. Arabic is a first-class language, not a translation layer.
class S {
  const S(this.isArabic);

  final bool isArabic;

  String _(String en, String ar) => isArabic ? ar : en;

  // Shell / navigation
  String get appName => 'DAYFLOW';
  String get home => _('Home', 'الرئيسية');
  String get myDay => _('My Day', 'يومي');
  String get guide => _('How to use', 'كيف تستخدمه');
  String get dayTemplate => _('Day template', 'قالب اليوم');
  String get statsTopThreeNote =>
      _('The three figures above are since the first session, not for the chosen period.', 'الأرقام الثلاثة أعلاه منذ أول جلسة، وليست للفترة المختارة.');
  String statsTodayVsYesterday(int today, int yesterday) =>
      _('Today $today min · yesterday $yesterday min', 'اليوم $today دقيقة · أمس $yesterday دقيقة');
  String statsDeltaDown(int d) => _('$d minutes less than yesterday', 'أقل بـ $d دقيقة من أمس');
  String statsDeltaUp(int d) => _('$d minutes more than yesterday', 'أكثر بـ $d دقيقة من أمس');
  String statsPeakHour(String hour, int minutes) =>
      _('Busiest hour: $hour — $minutes minutes', 'أعلى ساعة: $hour — $minutes دقيقة');
  String statsPeakMonth(String month, String hours) =>
      _('Best month: $month — $hours hours', 'أعلى شهر: $month — $hours ساعة');
  String get statsPlanToday => _('My day plan', 'خطة اليوم');
  String statsBlocksDone(int done, int total) => _('$done of $total blocks done', '$done من $total بلوك منجز');
  String statsBlocksLeft(int left, int plannedMin) =>
      _('$left left · $plannedMin minutes scheduled', 'باقي $left بلوك · $plannedMin دقيقة مجدولة');
  String statsFocusAside(int minutes, int sessions) =>
      _('Focus today: $minutes min in $sessions sessions', 'تركيز اليوم: $minutes دقيقة في $sessions جلسة');
  String statsYesterdayBlocks(int done, int total) => _('Yesterday: $done of $total', 'أمس: $done من $total');
  String get statsThisWeek => _('This week', 'هذا الأسبوع');
  String statsWeekBest(String day, int pct) => _('Best day: ${day} — ${pct}%', 'أفضل يوم: ${day} — ${pct}٪');
  String statsWeekWorst(String day, int pct) => _('Shortest day: ${day} — ${pct}%', 'أقصر يوم: ${day} — ${pct}٪');
  String statsDaysOfWeek(int done, int week) => _('${done} of ${week} days', '${done} من ${week} أيام');
  String get statsStreak => _('Consistency', 'الاستمرارية');
  String statsStreakLine(int streak, int last7) =>
      _('${streak} days in a row · ${last7} of the last 7 days', '${streak} أيام متتالية · ${last7} من آخر ٧ أيام');
  String get statsStreakNone => _('No streak yet. One session starts it.', 'لا سلسلة بعد. جلسة واحدة تبدأها.');
  String get statsSinceStart => _('Since the first session', 'منذ البداية');
  String get statsSessionsInRange => _('The sessions behind these numbers', 'الجلسات التي بُنيت عليها هذه الأرقام');
  String get statsNoSessionsYet => _('No sessions in this period yet.', 'لا جلسات في هذه الفترة بعد.');
  String get focusCustomMinutes => _('Minutes', 'دقائق');
  String focusMinutesHint(int m) => _('This session runs for $m minutes.', 'ستعمل هذه الجلسة $m دقيقة.');
  String get soundTestTitle => _('Timer sound test', 'اختبار صوت المؤقت');
  String get soundTestDesc => _('Posts a notification on the exact channel the end-of-session alarm uses, and plays the alarm sound directly. If you hear one and not the other, we know where the problem is.', 'يرسل إشعاراً على نفس قناة تنبيه نهاية الجلسة، ويشغّل صوت المنبه مباشرة. إن سمعت واحداً ولم تسمع الآخر، نعرف أين المشكلة.');
  String get soundTestButton => _('Try the sound', 'جرّب الصوت');
  String get soundTestDone => _('Sent. Did you hear it?', 'أُرسل. هل سمعته؟');
  String get soundTestFailed => _('Could not send. Notifications may be off for DAYFLOW.', 'لم يُرسل. ربما الإشعارات مغلقة لتطبيق DAYFLOW.');
  String get logSession => _('Log a session', 'سجّل جلسة');
  String logSessionSaved(int minutes) => _('Recorded $minutes minutes.', 'سُجّلت $minutes دقيقة.');
  String get confirm => _('Confirm', 'تأكيد');
  String get habits => _('Habits', 'العادات');
  String get progress => _('Progress', 'التقدم');
  String get profile => _('Profile', 'الملف');
  String get settings => _('Settings', 'الإعدادات');

  // Greetings
  String greeting(int hour) {
    if (hour < 5) return _('Late night', 'آخر الليل');
    if (hour < 12) return _('Good morning', 'صباح الخير');
    if (hour < 17) return _('Good afternoon', 'طاب نهارك');
    if (hour < 21) return _('Good evening', 'مساء الخير');
    return _('Good night', 'تصبح على خير');
  }

  /// Greeting that uses the person's name when they gave one.
  String greetingFor(int hour, String name) {
    final base = greeting(hour);
    final n = name.trim();
    if (n.isEmpty) return base;
    return '$base${isArabic ? '، ' : ', '}$n';
  }

  List<String> get motivation => isArabic
      ? const [
          'خطوة صغيرة اليوم أفضل من خطة كاملة غداً.',
          'التقدم هو مجموع الأيام العادية.',
          'ركّز على ما يهم، واترك الباقي.',
          'الاستمرارية تتفوق على الحماس.',
          'أنت تبني شيئاً، حتى في الأيام الهادئة.',
        ]
      : const [
          'A small step today beats a perfect plan tomorrow.',
          'Progress is the sum of ordinary days.',
          'Focus on what matters, let the rest wait.',
          'Consistency beats motivation.',
          'You are building something, even on quiet days.',
        ];

  // Dashboard
  String get todayPlan => _("Today's plan", 'خطة اليوم');
  String get dailyProgress => _('Daily progress', 'تقدم اليوم');
  String get completed => _('Completed', 'مكتمل');
  String get remaining => _('Remaining', 'متبقي');
  String get whatsNext => _("WHAT'S NEXT?", 'التالي');
  String get start => _('Start', 'ابدأ');
  String get pause => _('Pause', 'إيقاف مؤقت');
  String get resume => _('Resume', 'متابعة');
  String get finish => _('Finish', 'إنهاء');
  String get complete => _('Complete', 'تم');
  String get skip => _('Skip', 'تخطي');
  String get reschedule => _('Reschedule', 'إعادة جدولة');
  String get todaysOverview => _("Today's overview", 'نظرة على اليوم');
  String get quickActions => _('Quick actions', 'إجراءات سريعة');
  String get addTask => _('Add task', 'إضافة مهمة');
  String get startStudy => _('Study session', 'جلسة دراسة');
  String get startQuran => _('Quran', 'القرآن');
  String get startLecture => _('Lecture', 'محاضرة');
  String get startGym => _('Gym', 'الجيم');
  String get addReading => _('Reading', 'قراءة');
  String get noActivities => _('No activities planned for today.', 'لا توجد أنشطة مخططة اليوم.');
  String get planYourDay => _('Plan your day', 'خطط ليومك');
  String get allDone => _('Everything planned is done. Enjoy the rest of your day.', 'أنجزت كل ما خططته. استمتع ببقية يومك.');
  String get nextUp => _('Up next', 'التالي');
  String get nothingNext => _('Nothing left on the schedule.', 'لا شيء متبقٍ في الجدول.');

  // Activity statuses
  String get notStarted => _('Not started', 'لم يبدأ');
  String get inProgress => _('In progress', 'جارٍ');
  String get statusCompleted => _('Completed', 'مكتمل');
  String get skipped => _('Skipped', 'تم تخطيه');
  String get rescheduledStatus => _('Rescheduled', 'أعيدت جدولته');
  String get minutes => _('min', 'دقيقة');
  String get hours => _('h', 'س');
  String get today => _('Today', 'اليوم');
  String get yesterday => _('Yesterday', 'أمس');
  String get tomorrow => _('Tomorrow', 'غداً');

  // My Day
  String get timeline => _('Timeline', 'الجدول الزمني');
  String get addActivity => _('Add activity', 'إضافة نشاط');
  String get editActivity => _('Edit activity', 'تعديل النشاط');
  String get deleteActivity => _('Delete activity', 'حذف النشاط');
  String get title => _('Title', 'العنوان');
  String get description => _('Description', 'الوصف');
  String get category => _('Category', 'الفئة');
  String get startTime => _('Start time', 'وقت البداية');
  String get endTime => _('End time', 'وقت النهاية');
  String get duration => _('Duration', 'المدة');
  String get priority => _('Priority', 'الأولوية');
  String get reminder => _('Reminder', 'تذكير');
  String get notes => _('Notes', 'ملاحظات');
  String get repeat => _('Repeat', 'التكرار');
  String get everyDay => _('Every day', 'كل يوم');
  String get weekdays => _('Weekdays', 'أيام الأسبوع');
  String get weekends => _('Weekends', 'عطلة الأسبوع');
  String get once => _('Once', 'مرة واحدة');
  String get save => _('Save', 'حفظ');
  String get cancel => _('Cancel', 'إلغاء');
  String get delete => _('Delete', 'حذف');
  String get confirmDelete => _('Are you sure you want to delete this?', 'هل أنت متأكد من الحذف؟');
  String get cannotUndo => _('This cannot be undone.', 'لا يمكن التراجع عن هذا الإجراء.');
  String get conflicts => _('Schedule conflicts', 'تعارضات في الجدول');
  String get conflictBody => _('These activities overlap. Nothing was changed automatically.', 'هذه الأنشطة متداخلة. لم يتم تغيير شيء تلقائياً.');
  String get recoverSchedule => _('Recover schedule', 'إصلاح الجدول');
  String get recoverBody => _('Shift remaining activities so they start from now, keeping fixed activities in place.', 'نقل الأنشطة المتبقية لتبدأ من الآن، مع الحفاظ على الأنشطة الثابتة.');
  String get apply => _('Apply', 'تطبيق');
  String get preview => _('Preview', 'معاينة');
  String get noChange => _('Nothing to change.', 'لا يوجد ما يُغيّر.');
  String get flexible => _('Flexible time', 'وقت مرن');
  String get fixed => _('Fixed time', 'وقت ثابت');
  String get breakLabel => _('Break', 'راحة');

  // Categories
  String get catStudy => _('Study', 'دراسة');
  String get catQuran => _('Quran', 'قرآن');
  String get catLecture => _('Lectures', 'محاضرات');
  String get catGym => _('Gym', 'جيم');
  String get catReading => _('Reading', 'قراءة');
  String get catWork => _('Work', 'عمل');
  String get catPersonal => _('Personal', 'شخصي');
  String get catSleep => _('Sleep', 'نوم');
  String get catBreak => _('Break', 'راحة');
  String get catCustom => _('Custom', 'مخصص');

  // Habits
  String get habitTracker => _('Habit tracker', 'متابعة العادات');
  String get streak => _('Streak', 'سلسلة');
  String get days => _('days', 'يوم');
  String get week => _('Week', 'الأسبوع');
  String get month => _('Month', 'الشهر');
  String get target => _('Target', 'الهدف');
  String get todayProgress => _('Today', 'اليوم');
  String get addProgress => _('Add progress', 'إضافة تقدم');
  String get value => _('Amount', 'القيمة');
  String get habitHistory => _('Last 30 days', 'آخر ٣٠ يوماً');
  String get weekCompletion => _('This week', 'هذا الأسبوع');
  String get monthCompletion => _('This month', 'هذا الشهر');
  String get adjustGoal => _('Adjust today\u2019s goal', 'تعديل هدف اليوم');
  String get pauseHabit => _('Pause habit', 'إيقاف العادة مؤقتاً');
  String get resumeHabit => _('Resume habit', 'استئناف العادة');
  String get addHabit => _('New habit', 'عادة جديدة');
  String get editHabit => _('Edit habit', 'تعديل العادة');
  String get deleteHabit => _('Delete habit', 'حذف العادة');
  String get deleteHabitQuestion =>
      _('Delete this habit and its history? This cannot be undone.', 'حذف هذه العادة وسجلها؟ لا يمكن التراجع.');
  String get habitNameAr => _('Name in Arabic', 'الاسم بالعربية');
  String get habitNameEn => _('Name in English', 'الاسم بالإنجليزية');
  String get habitType => _('Type', 'النوع');
  String get typeDuration => _('Duration', 'مدة');
  String get typeQuantity => _('Quantity', 'كمية');
  String get typeCompletion => _('Just done / not done', 'تم أو لم يتم');
  String get unitAr => _('Unit in Arabic', 'الوحدة بالعربية');
  String get unitEn => _('Unit in English', 'الوحدة بالإنجليزية');
  String get habitIcon => _('Icon', 'الأيقونة');
  String get habitColour => _('Colour', 'اللون');
  String get habitDays => _('Days it applies', 'الأيام');
  String get habitEveryDay => _('Every day', 'كل يوم');
  String get habitWeekdaysOnly => _('Weekdays', 'أيام العمل');
  String get habitNameRequired => _('Write a name first', 'اكتب الاسم أولاً');
  String get habitSaved => _('Habit saved', 'تم حفظ العادة');
  String get habitDeleted => _('Habit deleted', 'تم حذف العادة');
  String get targetUnitHint => _('e.g. 20', 'مثال ٢٠');
  String get habitCustomTag => _('Yours', 'من عندك');
  String get focusTimer => _('Focus timer', 'مؤقت التركيز');
  String get focusPickTask => _('What are you working on?', 'على أي شيء ستعمل؟');
  String get focusStart => _('Start', 'ابدأ');
  String get focusPause => _('Pause', 'إيقاف مؤقت');
  String get focusResume => _('Resume', 'متابعة');
  String get focusCancel => _('Cancel session', 'إلغاء الجلسة');
  String get focusEndNow => _('End now', 'إنهاء الآن');
  String focusEndNowHint(int minutes) => _('Ends the session and saves the $minutes minutes you did.', 'ينهي الجلسة ويسجّل $minutes دقيقة التي عملتها.');
  String focusEndedEarlySaved(int minutes) =>
      _('Saved: $minutes minutes on this task.', 'سُجّلت $minutes دقيقة على هذه المهمة.');
  String get focusEndedEarlyNothing =>
      _('Under a minute, so nothing was saved.', 'أقل من دقيقة، فلم تُسجّل جلسة.');
  String get focusChangeTask => _('Change task', 'تغيير المهمة');
  String get focusDuration => _('Duration', 'المدة');
  String get focusEnded => _('Session finished', 'انتهت الجلسة');
  String focusEndedBody(String name) =>
      _('Focus session ended: $name. Tap to open DAYFLOW.', 'انتهت جلسة التركيز: $name. اضغط لفتح DAYFLOW.');
  String get focusSoundTitle => _('Sound when a session ends', 'صوت عند نهاية جلسة التركيز');
  String get focusSoundBody => _('Plays an alarm-style alert with vibration, even when the phone is on silent. Turn it off where sound would be rude.',
      'ينبّهك بصوت تنبيه واهتزاز حتى لو كان الهاتف صامتاً. أطفئه في الأماكن التي لا يليق فيها الصوت.');
  String get focusBreak => _('Take a 5 minute break', 'خُذ استراحة ٥ دقائق');
  String get focusNoBreak => _('Done for now', 'انتهيت الآن');
  String get focusBreakRunning => _('Break', 'استراحة');
  String get focusAfterSession => _('Short break after the session', 'استراحة قصيرة بعد الجلسة');
  String focusLogged(int minutes) => _('Logged $minutes min today', 'سُجّل $minutes دقيقة اليوم');
  String focusOnTask(int minutes) => _('Today on this task: $minutes min', 'اليوم على هذه المهمة: $minutes دقيقة');
  String get focusNoActivities => _('Add something to your day first', 'أضف شيئاً إلى يومك أولاً');
  String get focusStats => _('Focus statistics', 'إحصاءات التركيز');
  String get focusStatsEmpty => _('No focus sessions yet', 'لا توجد جلسات تركيز بعد');
  String get focusStatsEmptyBody => _('Run the focus timer once and the numbers here come from your own sessions.',
      'شغّل مؤقت التركيز مرة واحدة، وستأتي كل الأرقام هنا من جلساتك أنت.');
  String get focusStatsRangeEmpty => _('Nothing in this range', 'لا شيء في هذه الفترة');
  String get statsToday => _('Today', 'اليوم');
  String get statsWeek => _('Week', 'الأسبوع');
  String get statsMonth => _('Month', 'الشهر');
  String get statsCustom => _('Custom', 'مخصص');
  String get statsAllTime => _('Sessions', 'الجلسات');
  String get statsTotalHours => _('Hours', 'الساعات');
  String get statsBest => _('Longest', 'أطول جلسة');
  String statsBestOn(String date) => _('Longest session on $date', 'أطول جلسة كانت في $date');
  String get statsByTask => _('Where the time went', 'إلى أين ذهب الوقت');
  String get statsByHour => _('Hours you focus', 'الساعات التي تركّز فيها');
  String get statsTrend => _('Last six months', 'آخر ستة أشهر');
  String get statsYear => _('This year', 'هذه السنة');
  String get statsFromSessions =>
      _('Every number on this screen is computed from your own focus sessions.', 'كل رقم في هذه الشاشة محسوب من جلسات تركيزك أنت.');
  String get statsNoYesterday => _('Nothing yesterday either', 'ولا شيء أمس كذلك');
  String statsVsYesterday(String diff, int yesterday) =>
      _('$diff min vs yesterday ($yesterday min)', '$diff دقيقة مقابل أمس ($yesterday دقيقة)');
  String focusMinutesShort(int minutes) => _('$minutes min', '$minutes دقيقة');
  String focusSessionCount(int n) => _('$n sessions', '$n جلسة');
  String get minuteShort => _('m', 'د');  String get autoBackupTitle => _('Automatic backup', 'نسخة احتياطية تلقائية');
  String get autoBackupWhere =>
      _('A copy is written to Downloads/DAYFLOW on the phone once a day, keeping the last ten, one file per day. It survives deleting the app.',
        'تُكتب نسخة في مجلد Downloads/DAYFLOW على الهاتف مرة كل يوم، ويُحتفظ بآخر عشر نسخ، نسخة واحدة لكل يوم. تبقى بعد حذف التطبيق.');
  String get autoBackupNever => _('No backup yet', 'لا توجد نسخة بعد');
  String autoBackupLast(String when) => _('Last backup: $when', 'آخر نسخة: $when');
  String get autoBackupNow => _('Back up now', 'انسخ الآن');
  String get autoBackupDone => _('Backup written to Downloads/DAYFLOW', 'تم إنشاء النسخة في Downloads/DAYFLOW');
  String get autoBackupFailed => _('Could not write the backup', 'تعذّر إنشاء النسخة');
  String get minutesUnit => _('minutes', 'دقيقة');
  String get paused => _('Paused', 'متوقفة');
  String get restDay => _('Rest day', 'يوم راحة');

  // Study
  String get study => _('Study', 'الدراسة');
  String get subjects => _('Subjects', 'المواد');
  String get addSubject => _('Add subject', 'إضافة مادة');
  String get subjectName => _('Subject name', 'اسم المادة');
  String get topics => _('Topics', 'المواضيع');
  String get addTopic => _('Add topic', 'إضافة موضوع');
  String get topicTitle => _('Topic', 'الموضوع');
  String get level => _('Learning level', 'مستوى التعلم');
  String get lvlNotStarted => _('Not started', 'لم يبدأ');
  String get lvlStudied => _('Studied', 'تمت الدراسة');
  String get lvlUnderstood => _('Understood', 'مفهوم');
  String get lvlExplain => _('Can explain', 'يشرحه بنفسه');
  String get lvlPracticed => _('Practiced', 'تم التطبيق');
  String get lvlMastered => _('Mastered', 'متقن');
  String get startSession => _('Start session', 'بدء جلسة');
  String get endSession => _('End session', 'إنهاء الجلسة');
  String get sessionHistory => _('Session history', 'سجل الجلسات');
  String get learningObjectives => _('Learning objectives', 'أهداف التعلم');
  String get conceptsUnderstood => _('Concepts understood', 'مفاهيم مفهومة');
  String get conceptsExplainable => _('Concepts I can explain', 'مفاهيم أشرحها بنفسي');
  String get exercises => _('Practical exercises', 'تمارين عملية');
  String get weakPoints => _('Weak points', 'نقاط ضعف');
  String get openQuestions => _('Open questions', 'أسئلة معلقة');
  String get nextAction => _('Next recommended action', 'الخطوة التالية المقترحة');
  String get totalHours => _('Total hours', 'إجمالي الساعات');
  String get bySubject => _('Time by subject', 'الوقت حسب المادة');
  String get mastered => _('Mastered topics', 'مواضيع متقنة');
  String get needsRevision => _('Needs revision', 'تحتاج مراجعة');
  String get studyTarget => _('Daily study target', 'هدف الدراسة اليومي');
  String get pomodoro => _('Pomodoro', 'بومودورو');
  String get focus => _('Focus', 'تركيز');
  String get roadmap => _('Learning roadmap', 'خطة التعلم');
  String get markRevision => _('Flag for revision', 'تمييز للمراجعة');
  String get noSessions => _('No sessions yet.', 'لا توجد جلسات بعد.');
  String get selectTopic => _('Select a topic', 'اختر موضوعاً');

  // Quran
  String get quran => _('Quran', 'القرآن');
  String get juz => _('Juz', 'جزء');
  String get juzTarget => _('Daily target: 1 Juz', 'الهدف اليومي: جزء واحد');
  String get quranConsistency => _('Monthly consistency', 'الالتزام الشهري');
  String get readingStart => _('Reading start', 'بداية القراءة');
  String get readingEnd => _('Reading end', 'نهاية القراءة');
  String get markJuzComplete => _('Mark Juz complete', 'تم إتمام الجزء');
  String get juzNumber => _('Juz number', 'رقم الجزء');

  // Lectures
  String get lectures => _('Lectures', 'المحاضرات');
  String get lectureTarget => _('Daily target: 90 min', 'الهدف اليومي: ٩٠ دقيقة');
  String get lectureTitle => _('Lecture title', 'عنوان المحاضرة');
  String get listening => _('Listening', 'استماع');
  String get weeklyTotal => _('Weekly total', 'إجمالي الأسبوع');

  // Gym
  String get gym => _('Gym', 'الجيم');
  String get workout => _('Workout', 'تمرين');
  String get workoutType => _('Workout type', 'نوع التمرين');
  String get gymTarget => _('Daily target: 60 min', 'الهدف اليومي: ٦٠ دقيقة');
  String get gymDays => _('Workout days', 'أيام التمرين');
  String get weeklyConsistency => _('Weekly consistency', 'انتظام الأسبوع');
  String get restDayHint => _('Today is a rest day.', 'اليوم يوم راحة.');

  // Reading
  String get reading => _('Reading', 'القراءة');
  String get books => _('Books', 'الكتب');
  String get addBook => _('Add book', 'إضافة كتاب');
  String get bookTitle => _('Book title', 'عنوان الكتاب');
  String get author => _('Author', 'المؤلف');
  String get totalPages => _('Total pages', 'عدد الصفحات');
  String get currentPage => _('Current page', 'الصفحة الحالية');
  String get pagesRead => _('Pages read', 'صفحات مقروءة');
  String get currentBook => _('Currently reading', 'أقرأ الآن');
  String get finished => _('Finished', 'منتهي');
  String get readingGoal => _('Daily page goal', 'هدف الصفحات اليومي');
  String get logReading => _('Log reading', 'تسجيل قراءة');
  String get booksCompleted => _('Books completed', 'كتب مكتملة');
  String get noBooks => _('No books yet. Add the one you are reading.', 'لا كتب بعد. أضف الكتاب الذي تقرأه.');

  // Sleep
  String get sleep => _('Sleep', 'النوم');
  String get bedtime => _('Bedtime', 'وقت النوم');
  String get wakeUp => _('Wake-up', 'الاستيقاظ');
  String get sleepDuration => _('Sleep duration', 'مدة النوم');
  String get sleepConsistency => _('Sleep consistency', 'انتظام النوم');
  String get logSleep => _('Log sleep', 'تسجيل النوم');

  // Review
  String get dailyReview => _('Daily review', 'مراجعة اليوم');
  String get reviewIntro => _('Two minutes to close the day.', 'دقيقتان لإنهاء اليوم.');
  String get productivity => _('How productive was your day?', 'ما مدى إنتاجية يومك؟');
  String get accomplished => _('What did you accomplish?', 'ما الذي أنجزته؟');
  String get failedToComplete => _('What did you fail to complete?', 'ما الذي لم تكملّه؟');
  String get obstacle => _('What prevented you?', 'ما الذي منعك؟');
  String get biggestAchievement => _('Biggest achievement?', 'أكبر إنجاز؟');
  String get improveTomorrow => _('What to improve tomorrow?', 'ما الذي ستحسّنه غداً؟');
  String get saveReview => _('Save review', 'حفظ المراجعة');
  String get skipForNow => _('Skip for now', 'تخطي الآن');
  String get reviewSaved => _('Review saved', 'تم حفظ المراجعة');
  String get plannedVsDone => _('Planned vs completed', 'المخطط مقابل المنجز');
  String get summary => _('Summary', 'الملخص');

  // Analytics
  String get analytics => _('Analytics', 'التحليلات');
  String get daily => _('Daily', 'يومي');
  String get weekly => _('Weekly', 'أسبوعي');
  String get monthly => _('Monthly', 'شهري');
  String get consistency => _('Consistency', 'الالتزام');
  String get studyHours => _('Study hours', 'ساعات الدراسة');
  String get lectureMinutes => _('Lecture minutes', 'دقائق المحاضرات');
  String get gymSessions => _('Gym sessions', 'حصص الجيم');
  String get readingProgress => _('Reading', 'القراءة');
  String get planned => _('Planned', 'مخطط');
  String get actual => _('Actual', 'فعلي');
  String get trends => _('Trends', 'الاتجاهات');
  String get noData => _('Not enough data yet. Keep going.', 'لا توجد بيانات كافية بعد. استمر.');
  String get insights => _('Insights', 'ملاحظات');
  String get vsLastWeek => _('vs last week', 'مقارنة بالأسبوع الماضي');

  // Settings
  String get language => _('Language', 'اللغة');
  String get arabic => _('العربية', 'العربية');
  String get english => _('English', 'English');
  String get theme => _('Theme', 'المظهر');
  String get dark => _('Dark', 'داكن');
  String get light => _('Light', 'فاتح');
  String get system => _('System', 'النظام');
  String get notifications => _('Notifications', 'الإشعارات');
  String get notificationsDesc => _('Reminders for activities, habits, sleep and study.', 'تذكيرات للأنشطة والعادات والنوم والدراسة.');
  String get enableNotifications => _('Enable notifications', 'تفعيل الإشعارات');
  String get notificationPermissionDenied => _('Notification permission is off. Enable it in Android settings.', 'إذن الإشعارات مغلق. فعّله من إعدادات أندرويد.');
  String get backupRestore => _('Backup & restore', 'النسخ الاحتياطي والاستعادة');
  String get exportData => _('Export data', 'تصدير البيانات');
  String get importData => _('Import data', 'استيراد البيانات');
  String get exportDone => _('Backup saved', 'تم حفظ النسخة');
  String get importDone => _('Data restored', 'تمت استعادة البيانات');
  String get importInvalid => _('This file is not a valid DAYFLOW backup.', 'هذا الملف ليس نسخة احتياطية صحيحة.');
  String get importConfirm => _('Importing replaces all current data. Continue?', 'الاستيراد سيستبدل كل البيانات الحالية. هل تريد المتابعة؟');
  String get about => _('About', 'حول');

  // Profile
  String get profileSection => _('Profile', 'الملف الشخصي');
  String get yourName => _('Your name', 'اسمك');
  String get yourNameHint => _('How should DAYFLOW greet you?', 'كيف نناديك؟');
  String get addPhoto => _('Add a photo', 'أضف صورة');
  String get changePhoto => _('Change photo', 'تغيير الصورة');
  String get removePhoto => _('Remove photo', 'إزالة الصورة');
  String get photoOptional => _('Optional. Stored on this phone only, never uploaded.', 'اختياري. تُحفظ على هذا الهاتف فقط ولا تُرفع أبداً.');
  String get editProfile => _('Edit profile', 'تعديل الملف');
  String get profileIntro => _('This is your copy of DAYFLOW. Your name and photo stay on this phone.', 'هذه نسختك من DAYFLOW. اسمك وصورتك يبقيان على هذا الهاتف.');

  // Onboarding: what is in your day
  String get whatInYourDay => _('What is in your day?', 'ماذا في يومك؟');
  String get whatInYourDayDesc => _('Pick only what you actually do. Nothing is forced, and everything can be added later from My Day.', 'اختر فقط ما تفعله فعلاً. لا شيء مفروض، ويمكنك إضافة أي شيء لاحقاً من «يومي».');
  String get modulesHint => _('Each one adds its blocks to your day and its habit to your tracker.', 'كل قسم يضيف فتراته إلى يومك وعادته إلى متابعتك.');
  String get startEmpty => _('Start with an empty day', 'ابدأ بيوم فارغ');
  String get startEmptyDesc => _('Only waking up and the daily review. You build the rest yourself.', 'فقط الاستيقاظ والمراجعة اليومية، وتبني الباقي بنفسك.');
  String get moduleWork => _('Work & projects', 'العمل والمشاريع');
  String get moduleSleep => _('Sleep & wind down', 'النوم والاسترخاء');

  // Settings hub
  String get yourCopy => _('Your copy of DAYFLOW', 'نسختك من DAYFLOW');
  String get yourCopyDesc => _('Name, day, goals, habits, language, theme and reminders: everything is shaped here, by you.', 'الاسم واليوم والأهداف والعادات واللغة والمظهر والتذكيرات: كل شيء تُشكّله من هنا.');
  String get myDayGoals => _('My day & goals', 'يومي وأهدافي');
  String get myDayGoalsDesc => _('Wake-up, bedtime, study target, reading goal and workout days.', 'الاستيقاظ والنوم وهدف الدراسة وهدف القراءة وأيام التمرين.');
  String get startFresh => _('Start fresh', 'البدء من جديد');
  String get startFreshDesc => _('Erase everything on this phone and begin again from the welcome screen.', 'مسح كل شيء على هذا الهاتف والبدء من جديد من شاشة الترحيب.');
  String get startFreshConfirm => _('This erases your activities, habits, logs and profile on this phone. It cannot be undone.', 'سيُمسح كل شيء على هذا الهاتف: الأنشطة والعادات والسجلات والملف. لا يمكن التراجع.');
  String get profileSaved => _('Profile saved', 'تم حفظ الملف');
  String get analyticsFor => _('Progress for', 'تقدم');
  String get reviewFor => _('Your day, reviewed', 'مراجعتك ليومك');

  String get aboutBody => _('DAYFLOW 1.2 — your personal life operating system. Offline, private, yours.', 'DAYFLOW 1.2 — نظام تشغيل حياتك الشخصي. يعمل دون إنترنت، وبياناتك لك.');
  String get resetOnboarding => _('Run onboarding again', 'إعادة التشغيل الأولي');
  String get dangerZone => _('Danger zone', 'منطقة الخطر');
  String get clearToday => _('Clear today\u2019s logs', 'مسح سجلات اليوم');
  String get activityReminders => _('Activity reminders', 'تذكيرات الأنشطة');
  String get sleepReminders => _('Sleep reminders', 'تذكيرات النوم');
  String get habitReminders => _('Habit reminders', 'تذكيرات العادات');
  String get studyReminder => _('Study reminder', 'تذكير الدراسة');
  String get version => _('Version', 'الإصدار');

  // Onboarding
  String get onbWelcome => _('Welcome to DAYFLOW', 'مرحباً بك في DAYFLOW');
  String get onbIntro => _('One calm place for study, worship, training, reading and rest.', 'مكان واحد هادئ للدراسة والعبادة والتمرين والقراءة والراحة.');
  String get onbLanguage => _('Choose your language', 'اختر لغتك');
  String get onbTheme => _('Choose your theme', 'اختر المظهر');
  String get onbDay => _('Set your day', 'حدد يومك');
  String get onbGoals => _('Your daily goals', 'أهدافك اليومية');
  String get onbHabits => _('Pick your habits', 'اختر عاداتك');
  String get onbNotifications => _('Reminders', 'التذكيرات');
  String get continueLabel => _('Continue', 'متابعة');
  String get getStarted => _('Get started', 'لنبدأ');
  String get back => _('Back', 'رجوع');
  String get wakeUpTime => _('I wake up at', 'أستيقظ الساعة');
  String get bedtimeTime => _('I sleep at', 'أنام الساعة');
  String get studyTargetHours => _('Study target (hours/day)', 'هدف الدراسة (ساعات/يوم)');
  String get chooseGymDays => _('Workout days', 'أيام التمرين');
  String get skipOnboarding => _('Skip', 'تخطي');

  // Tasks
  String get tasks => _('Tasks', 'المهام');
  String get taskTitle => _('Task', 'المهمة');
  String get dueDate => _('Due', 'الاستحقاق');
  String get noTasks => _('No open tasks.', 'لا مهام مفتوحة.');
  String get done => _('Done', 'منجز');
  String get active => _('Active', 'مفعّل');
  String get totalToday => _('today', 'اليوم');

  // Common
  String get close => _('Close', 'إغلاق');
  String get doneLabel => _('Done', 'تم');
  String get error => _('Something went wrong', 'حدث خطأ ما');
  String get required => _('Required', 'مطلوب');
  String get invalidNumber => _('Enter a valid number', 'أدخل رقماً صحيحاً');
  String get all => _('All', 'الكل');
  String get none => _('None', 'لا شيء');
  String get open => _('Open', 'مفتوح');
  String get summaryOf => _('Summary of', 'ملخص');

  String dayCount(int n) => isArabic ? '$n يوم' : '$n ${n == 1 ? 'day' : 'days'}';
  String topicCount(int n) => isArabic ? '$n ${n == 1 ? 'موضوع' : 'مواضيع'}' : '$n ${n == 1 ? 'topic' : 'topics'}';

  // Weekday short names
  List<String> get weekdayShort => isArabic
      ? const ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح']
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  List<String> get weekdayShortSunFirst => isArabic
      ? const ['أح', 'إث', 'ثل', 'أر', 'خم', 'جم', 'سب']
      : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  List<String> get weekdayLong => isArabic
      ? const ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد']
      : const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
}

extension SContext on BuildContext {
  // Kept for widgets that cannot reach Riverpod; mirrors the active locale.
  S get s => S(Localizations.localeOf(this).languageCode == 'ar');
}
