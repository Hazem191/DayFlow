import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});

  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  double _juz = 1;
  int? _startMin;
  int? _endMin;
  final _notes = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final today = state.quranToday;
    if (!_seeded) {
      _juz = (today?.juz == null || today!.juz == 0) ? 1 : today.juz;
      _startMin = today?.startTime == null ? null : int.tryParse(today!.startTime!);
      _endMin = today?.endTime == null ? null : int.tryParse(today!.endTime!);
      _notes.text = today?.notes ?? '';
      _seeded = true;
    }

    final completedDays = <String, double>{
      for (final q in state.quranLogs) q.date: q.completed ? 1 : (q.juz).clamp(0.0, 1.0),
    };
    final weekCompleted = state.quranLogs
        .where((q) => q.completed && q.date.compareTo(dateKey(DateTime.now().subtract(const Duration(days: 6)))) >= 0)
        .length;

    return Scaffold(
      appBar: AppBar(title: Text(s.quran)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.mosque_rounded, color: c.success, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.juzTarget, style: Theme.of(context).textTheme.titleMedium)),
                    if (today?.completed == true)
                      CategoryPill(label: s.done, color: c.success, icon: Icons.check_rounded, dense: true),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(s.juzNumber, style: TextStyle(fontSize: 13, color: c.textMuted)),
                    const Spacer(),
                    _RoundBtn(icon: Icons.remove_rounded, onTap: () => setState(() => _juz = (_juz - 0.25).clamp(0.25, 30))),
                    SizedBox(
                      width: 64,
                      child: Text(
                        _juz.toStringAsFixed(_juz % 1 == 0 ? 0 : 2),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _RoundBtn(icon: Icons.add_rounded, onTap: () => setState(() => _juz = (_juz + 0.25).clamp(0.25, 30))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: LabeledField(
                        label: s.readingStart,
                        child: TimeField(
                          minutes: _startMin ?? state.wakeMin,
                          arabic: s.isArabic,
                          onChanged: (v) => setState(() => _startMin = v),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LabeledField(
                        label: s.readingEnd,
                        child: TimeField(
                          minutes: _endMin ?? (state.wakeMin + 60),
                          arabic: s.isArabic,
                          onChanged: (v) => setState(() => _endMin = v),
                        ),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: InputDecoration(hintText: s.notes),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    await ref.read(appStoreProvider.notifier).saveQuranLog(QuranLog(
                          id: 0,
                          date: dateKey(DateTime.now()),
                          juz: _juz,
                          completed: _juz >= 1,
                          startTime: (_startMin ?? state.wakeMin).toString(),
                          endTime: (_endMin ?? (state.wakeMin + 60)).toString(),
                          notes: _notes.text.trim(),
                        ));
                    if (context.mounted) showSnack(context, s.markJuzComplete);
                  },
                  child: Text(s.markJuzComplete),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: StatTile(label: s.week, value: '$weekCompleted', unit: '/ 7', icon: Icons.calendar_view_week_rounded, accent: c.success)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.streak, value: '${_streak(state)}', unit: s.days, icon: Icons.local_fire_department_rounded, accent: c.warning)),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeader(title: s.quranConsistency),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Heatmap(days: state.lastNDays(35), values: completedDays, color: c.success),
                const SizedBox(height: 12),
                Text(
                  s.isArabic ? 'كل مربع يمثل يوماً. الأغمق يعني إتمام جزء كامل.' : 'Each square is a day. Darker means a full Juz.',
                  style: TextStyle(fontSize: 11, color: c.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _streak(AppState state) {
    var streak = 0;
    var day = DateTime.now();
    for (var i = 0; i < 200; i++) {
      final key = dateKey(day);
      final logs = state.quranLogs.where((q) => q.date == key).toList();
      final ok = logs.isNotEmpty && (logs.first.completed || logs.first.juz >= 1);
      if (ok) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else if (i == 0) {
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: c.surfaceAlt, shape: BoxShape.circle),
        child: Icon(icon, size: 18, color: c.textPrimary),
      ),
    );
  }
}
