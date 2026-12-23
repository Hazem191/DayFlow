import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

/// How to use the app, in plain sentences. Always reachable, not only on the
/// first run: he asked for the method to be explainable whenever he looks.
class GuideScreen extends ConsumerWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final ar = s.isArabic;

    final sections = <_Section>[
      _Section(
        icon: Icons.wb_sunny_outlined,
        color: c.warning,
        title: ar ? 'في الصباح' : 'In the morning',
        lines: ar
            ? [
                'افتح التطبيق وستجد يومك جاهزاً أمامك: البلوك التالي ووقته ومدته.',
                'اضغط ابدأ على البلوك التالي. يبدأ المؤقت ويبقى يعمل لو خرجت من التطبيق أو أغلقت الشاشة.',
                'لا تُعدّل شيئاً في الصباح. البلوكات جاهزة، وكل ما عليك أن تبدأ.',
              ]
            : [
                'Open the app and your day is already there: the next block, its time and its length.',
                'Press Start on the next block. The timer keeps running if you leave the app or lock the screen.',
                'Do not rearrange anything in the morning. The blocks are ready; all you do is start.',
              ],
      ),
      _Section(
        icon: Icons.timelapse_rounded,
        color: c.primary,
        title: ar ? 'خلال اليوم' : 'During the day',
        lines: ar
            ? [
                'بلوك واحد في كل مرة. عندما ينتهي، ارجع واضغط تم، أو ابدأ الذي بعده.',
                'إن انتهى الوقت ولم تُكمل، سجّل ما قضيته فعلاً بدل أن تلغي الجلسة. الناقص ليس فشلاً.',
                'المؤقت يعمل في الخلفية: الإشعار يعرض الوقت الباقي واسم المهمة، ومنه توقف مؤقتاً أو تنهِ الجلسة.',
                'لو تغيّر يومك، اضغط تعديل يومي من الشاشة الأولى: تأخير بلوك، تغيير مدته، أو حذفه.',
              ]
            : [
                'One block at a time. When it ends, come back and mark it done, or start the next one.',
                'If the time ran out and you did not finish, log the minutes you actually spent instead of cancelling. Short is not failure.',
                'The timer runs in the background: the notification shows the time left and the task, and you can pause or stop from it.',
                'If the day changes, press Edit my day on the first screen: delay a block, change its length, or remove it.',
              ],
      ),
      _Section(
        icon: Icons.nightlight_outlined,
        color: c.primary,
        title: ar ? 'في المساء' : 'In the evening',
        lines: ar
            ? [
                'بلوك المراجعة اليومية دقيقتان: ماذا أنجزت، وما الذي ستفعله غداً.',
                'ثم الاسترخاء: بدون شاشات، ثم النوم في وقته.',
                'التقدم يفتح لك الأسبوع والشهر: عدد الجلسات والوقت لكل عادة ومهمة.',
              ]
            : [
                'The daily review block is two minutes: what you did, and what tomorrow looks like.',
                'Then wind down: no screens, then sleep at its time.',
                'Progress opens the week and the month: sessions and time for each habit and task.',
              ],
      ),
      _Section(
        icon: Icons.tune_rounded,
        color: c.success,
        title: ar ? 'أدوات تحتاجها أحياناً' : 'Tools you will need sometimes',
        lines: ar
            ? [
                'قالب اليوم: من الإعدادات تختار يوماً متوازناً أو يوم دراسة أو يوماً خفيفاً، فيُبنى يومك جاهزاً في لحظة.',
                'العادات: للقرآن والقراءة والدراسة والجيم، ولكل عادة هدف يومي وأيام تعمل فيها.',
                'جلسة التركيز: لمهمة واحدة، بعدّاد وإحصاءات لما أنجزته فعلاً.',
                'النسخ الاحتياطي: نسخة يومية تلقائية في مجلد Downloads/DAYFLOW على هاتفك، ولا شيء يخرج من الجهاز.',
                'كل شيء على هاتفك: لا حساب، ولا إنترنت مطلوب.',
              ]
            : [
                'Day template: in Settings pick a balanced day, a study day or a light day, and your day is built ready in a moment.',
                'Habits: for Quran, reading, study and gym, each with a daily target and the days it applies to.',
                'Focus session: one task, a countdown, and statistics for the time you actually spent.',
                'Backup: an automatic daily copy in Downloads/DAYFLOW on your phone. Nothing leaves the device.',
                'Everything stays on your phone: no account, no internet needed.',
              ],
      ),
    ];

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(ar ? 'كيف تستخدمه' : 'How to use it'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 32),
        children: [
          Text(
            ar
                ? 'التطبيق يعمل بخطوة واحدة في كل مرة: تعرف ما عليك الآن، تبدأه، وتنتهي. لا تحتاج أن تفهم كل شيء قبل أن تستخدمه.'
                : 'The app works one step at a time: know what is on you now, start it, finish it. You do not need to understand all of it before using it.',
            style: TextStyle(color: c.textMuted, height: 1.7, fontSize: 14),
          ),
          const SizedBox(height: 20),
          for (final section in sections) ...[
            _SectionCard(section: section),
            const SizedBox(height: 14),
          ],
          OutlinedButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: Text(ar ? 'اذهب إلى يومي' : 'Go to my day'),
          ),
        ],
      ),
    );
  }
}

class _Section {
  const _Section({required this.icon, required this.color, required this.title, required this.lines});

  final IconData icon;
  final Color color;
  final String title;
  final List<String> lines;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section});

  final _Section section;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(section.icon, size: 18, color: section.color),
              const SizedBox(width: 8),
              Text(section.title, style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          for (final line in section.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 6, left: 6),
                    child: Container(width: 5, height: 5, decoration: BoxDecoration(color: c.textMuted, shape: BoxShape.circle)),
                  ),
                  Expanded(
                    child: Text(line, style: TextStyle(color: c.textMuted, height: 1.65, fontSize: 13.5)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
