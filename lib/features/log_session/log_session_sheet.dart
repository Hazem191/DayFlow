import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

/// Records work that happened without the app: pick the block, how long it
/// took, and when. Defaults to now so a same-day entry is two taps.
Future<void> showLogSessionSheet(BuildContext context, WidgetRef ref, AppState state, {DateTime? now}) async {
  final activities = state.activities.where((a) => a.enabled).toList()
    ..sort((a, b) => a.startMin.compareTo(b.startMin));
  if (activities.isEmpty) {
    final s = ref.read(stringsProvider);
    showSnack(context, s.noData);
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _LogSessionSheet(activities: activities, state: state, now: now),
  );
}

class _LogSessionSheet extends ConsumerStatefulWidget {
  const _LogSessionSheet({required this.activities, required this.state, this.now});

  final List<Activity> activities;
  final AppState state;

  /// Fixed in tests so the "now" chip is stable; real use passes nothing.
  final DateTime? now;

  @override
  ConsumerState<_LogSessionSheet> createState() => _LogSessionSheetState();
}

class _LogSessionSheetState extends ConsumerState<_LogSessionSheet> {
  static const _durations = [10, 15, 20, 30, 45, 60, 90];

  late Activity _activity;
  int _minutes = 30;
  late final DateTime _initialNow = widget.now ?? DateTime.now();
  late DateTime _at = _initialNow;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Start from the block that is actually next, so the common case is one tap.
    final next = widget.state.nextActivity;
    _activity = widget.activities.firstWhere(
      (a) => next != null && a.id == next.id,
      orElse: () => widget.activities.first,
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
    );
    if (picked == null) return;
    final now = _initialNow;
    setState(() => _at = DateTime(now.year, now.month, now.day, picked.hour, picked.minute));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref.read(appStoreProvider.notifier).logManualSession(
          activity: _activity,
          minutes: _minutes,
          at: _at,
        );
    if (!mounted) return;
    final s = ref.read(stringsProvider);
    Navigator.of(context).pop();
    showSnack(context, s.logSessionSaved(_minutes));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final ar = s.isArabic;

    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border.all(color: c.border),
      ),
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(ar ? 'سجّل جلسة' : 'Log a session', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              ar ? 'لما فعلته بدون مؤقت. الوقت الآن افتراضياً.' : 'For work you did without a timer. The time defaults to now.',
              style: TextStyle(fontSize: 12, color: c.textMuted, height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(ar ? 'ما الذي فعلته؟' : 'What did you do?', style: TextStyle(fontSize: 12.5, color: c.textMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in widget.activities)
                  _Chip(
                    label: a.title,
                    selected: a.id == _activity.id,
                    onTap: () => setState(() => _activity = a),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(ar ? 'كم دقيقة؟' : 'How many minutes?', style: TextStyle(fontSize: 12.5, color: c.textMuted)),
            const SizedBox(height: 8),
            // Four to a row on a narrow phone, three under them: an even grid
            // rather than a row that leaves one chip stranded on its own line.
            LayoutBuilder(
              builder: (context, box) {
                const perRow = 4;
                const gap = 6.0;
                final width = (box.maxWidth - gap * (perRow - 1)) / perRow;
                return Wrap(
                  spacing: gap,
                  runSpacing: 8,
                  children: [
                    for (final m in _durations)
                      SizedBox(
                        width: width,
                        child: _Chip(
                          label: ar ? '$m د' : '$m min',
                          selected: m == _minutes,
                          onTap: () => setState(() => _minutes = m),
                          centered: true,
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(ar ? 'متى؟' : 'When?', style: TextStyle(fontSize: 12.5, color: c.textMuted)),
                const SizedBox(width: 10),
                _Chip(
                  label: ar ? 'الآن' : 'Now',
                  selected: _at == _initialNow,
                  onTap: () => setState(() => _at = _initialNow),
                ),
                const SizedBox(width: 8),
                _Chip(
                  label: timeLabel(_at.hour * 60 + _at.minute, arabic: ar),
                  selected: _at != _initialNow,
                  onTap: _pickTime,
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(ar ? 'سجّلها' : 'Record it'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.centered = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? c.primarySoft : c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Text(
          label,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 12.5,
            color: selected ? c.primary : c.textPrimary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
