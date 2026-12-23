/// Ready-made day structures. The point is that a new install opens with a day
/// that is already filled, so nobody has to build a plan from an empty form
/// before they can start. Titles match the seeded day so the Arabic
/// localisation pass still translates them.
library;

class TemplateBlock {
  const TemplateBlock(
    this.title,
    this.description,
    this.category,
    this.startMin,
    this.durationMin, {
    this.fixed = false,
  });

  final String title;
  final String description;
  final String category;
  final int startMin;
  final int durationMin;
  final bool fixed;
}

class DayTemplate {
  const DayTemplate({
    required this.key,
    required this.nameEn,
    required this.nameAr,
    required this.noteEn,
    required this.noteAr,
    required this.blocks,
  });

  final String key;
  final String nameEn;
  final String nameAr;
  final String noteEn;
  final String noteAr;
  final List<TemplateBlock> blocks;

  String name(bool arabic) => arabic ? nameAr : nameEn;
  String note(bool arabic) => arabic ? noteAr : noteEn;
}

/// The day most people can keep: one study block, one Quran block, one reading
/// block, exercise, and a short close at night. Nine blocks, not nineteen.
const balancedDay = DayTemplate(
  key: 'balanced',
  nameEn: 'A balanced day',
  nameAr: 'يوم متوازن',
  noteEn: 'Study, Quran, reading and exercise, with room left over.',
  noteAr: 'دراسة وقرآن وقراءة وتمرين، مع مساحة فارغة لبقية يومك.',
  blocks: [
    TemplateBlock('Wake up', 'Fajr, water, and a quiet start.', 'personal', 300, 20, fixed: true),
    TemplateBlock('Quran — 1 Juz', 'Read one complete Juz.', 'quran', 330, 30),
    TemplateBlock('Deep study — C# / .NET', 'Focus block: one topic, no context switching.', 'study', 400, 90),
    TemplateBlock('Breakfast', 'Slow breakfast, no screens.', 'break', 540, 30),
    TemplateBlock('Gym session', 'Strength or conditioning.', 'gym', 1020, 45),
    TemplateBlock('Reading', 'Read your current book.', 'reading', 1230, 30),
    TemplateBlock('Daily review', 'Close the day in two minutes.', 'personal', 1290, 15),
    TemplateBlock('Wind down', 'No screens. Prepare for tomorrow.', 'sleep', 1305, 30),
    TemplateBlock('Sleep', 'Bedtime target.', 'sleep', 1335, 480, fixed: true),
  ],
);

/// For a season of heavy study. Two study blocks, still one page of a day.
const focusedDay = DayTemplate(
  key: 'focused',
  nameEn: 'A study day',
  nameAr: 'يوم دراسة مركّز',
  noteEn: 'Two study blocks and the essentials. Nothing else is expected of you.',
  noteAr: 'جلستا دراسة والأساسيات فقط. لا شيء آخر مطلوب منك في هذا اليوم.',
  blocks: [
    TemplateBlock('Wake up', 'Fajr, water, and a quiet start.', 'personal', 300, 20, fixed: true),
    TemplateBlock('Quran — 1 Juz', 'Read one complete Juz.', 'quran', 330, 30),
    TemplateBlock('Deep study — C# / .NET', 'Focus block: one topic, no context switching.', 'study', 400, 120),
    TemplateBlock('Short break', 'Stand up, stretch, water.', 'break', 520, 15),
    TemplateBlock('Deep study — second block', 'Second focused block or practical exercises.', 'study', 535, 90),
    TemplateBlock('Gym session', 'Strength or conditioning.', 'gym', 1080, 45),
    TemplateBlock('Reading', 'Read your current book.', 'reading', 1230, 30),
    TemplateBlock('Daily review', 'Close the day in two minutes.', 'personal', 1290, 15),
    TemplateBlock('Sleep', 'Bedtime target.', 'sleep', 1335, 480, fixed: true),
  ],
);

/// For a day that is already full: the smallest version that still counts.
const lightDay = DayTemplate(
  key: 'light',
  nameEn: 'A light day',
  nameAr: 'يوم خفيف',
  noteEn: 'Six short blocks. Enough to keep the thread on a hard day.',
  noteAr: 'ستة بلوكات قصيرة. تكفي لتبقى متصلاً بيومك في الأيام الصعبة.',
  blocks: [
    TemplateBlock('Wake up', 'Fajr, water, and a quiet start.', 'personal', 300, 20, fixed: true),
    TemplateBlock('Quran — 1 Juz', 'Read a page or two, whatever you can.', 'quran', 330, 20),
    TemplateBlock('Deep study — C# / .NET', 'One small topic, done properly.', 'study', 480, 45),
    TemplateBlock('Reading', 'A few pages.', 'reading', 1230, 20),
    TemplateBlock('Daily review', 'Two minutes, then close.', 'personal', 1290, 10),
    TemplateBlock('Sleep', 'Bedtime target.', 'sleep', 1335, 480, fixed: true),
  ],
);

const dayTemplates = <DayTemplate>[balancedDay, focusedDay, lightDay];

DayTemplate templateByKey(String? key) =>
    dayTemplates.firstWhere((t) => t.key == key, orElse: () => balancedDay);

/// Arabic wording for the template blocks, so a template applied in Arabic
/// arrives in Arabic rather than English names inside an Arabic screen.
const _titlesAr = {
  'Wake up': 'الاستيقاظ',
  'Quran — 1 Juz': 'القرآن — جزء واحد',
  'Deep study — C# / .NET': 'دراسة عميقة — C# / .NET',
  'Deep study — second block': 'دراسة عميقة — الجلسة الثانية',
  'Short break': 'راحة قصيرة',
  'Breakfast': 'الإفطار',
  'Gym session': 'حصة الجيم',
  'Reading': 'القراءة',
  'Daily review': 'المراجعة اليومية',
  'Wind down': 'الاسترخاء',
  'Sleep': 'النوم',
};

const _descriptionsAr = {
  'Wake up': 'الفجر، ماء، وبداية هادئة.',
  'Quran — 1 Juz': 'اقرأ جزءاً كاملاً.',
  'Deep study — C# / .NET': 'جلسة تركيز: موضوع واحد بدون تشتيت.',
  'Deep study — second block': 'جلسة تركيز ثانية أو تمارين عملية.',
  'Short break': 'قف، تمدد، اشرب ماء.',
  'Breakfast': 'إفطار على مهل بدون شاشات.',
  'Gym session': 'تمرين قوة أو كارديو.',
  'Reading': 'اقرأ كتابك الحالي.',
  'Daily review': 'أنهِ يومك في دقيقتين.',
  'Wind down': 'بدون شاشات. استعد للغد.',
  'Sleep': 'وقت النوم المستهدف.',
  'Read a page or two, whatever you can.': 'اقرأ صفحة أو صفحتين، ما تستطيعه.',
  'One small topic, done properly.': 'موضوع صغير واحد، بإتقان.',
  'A few pages.': 'بضع صفحات.',
  'Two minutes, then close.': 'دقيقتان ثم أنهِ يومك.',
};

String templateTitle(TemplateBlock b, bool arabic) => arabic ? (_titlesAr[b.title] ?? b.title) : b.title;

String templateDescription(TemplateBlock b, bool arabic) =>
    arabic ? (_descriptionsAr[b.description] ?? b.description) : b.description;
