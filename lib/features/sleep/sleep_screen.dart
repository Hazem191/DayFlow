import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class SleepScreen extends ConsumerStatefulWidget {
  const SleepScreen({super.key});

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  int? _bed;
  int? _wake;
  bool _seeded = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (!_seeded) {
      _bed = state.sleepToday?.bedMin ?? state.bedMin;
      _wake = state.sleepToday?.wakeMin ?? state.wakeMin;
      _seeded = true;
    }
    final bed = _bed ?? state.bedMin;
    final wake = _wake ?? state.wakeMin;
    var minutes = wake - bed;
    if (minutes <= 0) minutes += 1440;

    final logs = state.sleepLogs.take(7).toList();
    final avg = logs.isEmpty ? 0 : (logs.fold<int>(0, (a, b) => a + b.minutes) / logs.length).round();

    return Scaffold(
      appBar: AppBar(title: Text(s.sleep)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.bedtime_outlined, color: c.primary, size: 20),
                    const SizedBox(width: 10),
                    Text(s.logSleep, style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: LabeledField(
                        label: s.bedtime,
                        child: TimeField(minutes: bed, arabic: s.isArabic, onChanged: (v) => setState(() => _bed = v)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LabeledField(
                        label: s.wakeUp,
                        child: TimeField(minutes: wake, arabic: s.isArabic, onChanged: (v) => setState(() => _wake = v)),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(s.sleepDuration, style: TextStyle(fontSize: 13, color: c.textMuted)),
                    const Spacer(),
                    Text(minutesLabel(minutes, arabic: s.isArabic), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    await ref.read(appStoreProvider.notifier).logSleep(bed, wake);
                    if (context.mounted) showSnack(context, s.save);
                  },
                  child: Text(s.save),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: StatTile(label: s.sleepConsistency, value: minutesLabel(avg, arabic: s.isArabic), icon: Icons.insights_rounded, accent: c.primary)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.target, value: '8', unit: s.hours, icon: Icons.flag_outlined, accent: c.warning)),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeader(title: s.habitHistory),
          if (logs.isEmpty)
            EmptyState(icon: Icons.bedtime_outlined, title: s.noData)
          else
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < logs.length; i++) ...[
                    if (i > 0) Divider(color: c.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(logs[i].date, style: const TextStyle(fontSize: 13.5)),
                      subtitle: Text(
                        '${timeLabel(logs[i].bedMin, arabic: s.isArabic)} → ${timeLabel(logs[i].wakeMin, arabic: s.isArabic)}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Text(minutesLabel(logs[i].minutes, arabic: s.isArabic), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
