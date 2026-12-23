import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

/// Icons a habit can use. Keys match [appIcon].
const List<String> habitIconKeys = [
  'spark', 'target', 'check', 'timer', 'chart', 'book', 'book_open', 'read',
  'quran', 'headphones', 'dumbbell', 'briefcase', 'sun', 'moon', 'sleep',
  'coffee', 'user',
];

const List<int> habitPalette = [
  0xFF8B7CF6, 0xFF4CC38A, 0xFF56A8F5, 0xFFF0B45C, 0xFFE86FA6, 0xFFEF6B6B,
  0xFF3EC8C0, 0xFFB08CF6,
];

/// Create or edit one habit. Everything the habit row can hold is here: both
/// names, type, target, both units, icon, colour and the weekdays it applies to.
class HabitEditorScreen extends ConsumerStatefulWidget {
  const HabitEditorScreen({super.key, this.habit});

  /// Null when creating a new habit.
  final Habit? habit;

  @override
  ConsumerState<HabitEditorScreen> createState() => _HabitEditorScreenState();
}

class _HabitEditorScreenState extends ConsumerState<HabitEditorScreen> {
  late final TextEditingController _nameAr;
  late final TextEditingController _nameEn;
  late final TextEditingController _target;
  late final TextEditingController _unitAr;
  late final TextEditingController _unitEn;
  late HabitType _type;
  late String _icon;
  late int _color;
  late Set<int> _days;
  bool _saving = false;

  bool get _isNew => widget.habit == null;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _nameAr = TextEditingController(text: h?.nameAr ?? '');
    _nameEn = TextEditingController(text: h?.nameEn ?? '');
    _target = TextEditingController(text: _fmt(h?.target ?? 1));
    _unitAr = TextEditingController(text: h?.unitAr ?? '');
    _unitEn = TextEditingController(text: h?.unitEn ?? '');
    _type = h?.type ?? HabitType.quantity;
    _icon = h?.icon ?? 'spark';
    _color = h?.color ?? habitPalette.first;
    _days = h?.weekdaySet ?? {1, 2, 3, 4, 5, 6, 7};
  }

  @override
  void dispose() {
    _nameAr.dispose();
    _nameEn.dispose();
    _target.dispose();
    _unitAr.dispose();
    _unitEn.dispose();
    super.dispose();
  }

  static String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  Future<void> _save() async {
    final s = ref.read(stringsProvider);
    final ar = _nameAr.text.trim();
    final en = _nameEn.text.trim();
    final target = double.tryParse(_target.text.trim().replaceAll(',', '.')) ?? 0;
    if (ar.isEmpty && en.isEmpty) {
      showSnack(context, s.habitNameRequired, error: true);
      return;
    }
    if (_days.isEmpty) {
      showSnack(context, s.habitDays, error: true);
      return;
    }
    setState(() => _saving = true);
    final days = (_days.toList()..sort()).join(',');
    final habit = Habit(
      id: widget.habit?.id ?? 0,
      key: widget.habit?.key ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      nameEn: en.isEmpty ? ar : en,
      nameAr: ar.isEmpty ? en : ar,
      type: _type,
      target: target <= 0 ? 1 : target,
      unitEn: _type == HabitType.completion ? '' : _unitEn.text.trim(),
      unitAr: _type == HabitType.completion ? '' : _unitAr.text.trim(),
      icon: _icon,
      color: _color,
      enabled: widget.habit?.enabled ?? true,
      paused: widget.habit?.paused ?? false,
      weekdays: days,
    );
    try {
      final store = ref.read(appStoreProvider.notifier);
      if (_isNew) {
        await store.createHabit(habit);
      } else {
        await store.updateHabit(habit);
      }
      if (mounted) {
        showSnack(context, s.habitSaved);
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, '${s.error}: $e', error: true);
      }
    }
  }

  Future<void> _delete() async {
    final s = ref.read(stringsProvider);
    final habit = widget.habit;
    if (habit == null) return;
    final ok = await confirmDialog(
      context,
      title: s.deleteHabit,
      message: s.deleteHabitQuestion,
      confirmLabel: s.deleteHabit,
    );
    if (!ok) return;
    await ref.read(appStoreProvider.notifier).deleteHabit(habit);
    if (mounted) {
      showSnack(context, s.habitDeleted);
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final label = TextStyle(fontSize: 12, color: c.textMuted, fontWeight: FontWeight.w600);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? s.addHabit : s.editHabit),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(s.save, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 40),
        children: [
          TextField(
            controller: _nameAr,
            textDirection: TextDirection.rtl,
            decoration: InputDecoration(labelText: s.habitNameAr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameEn,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: s.habitNameEn),
          ),
          const SizedBox(height: 20),
          Text(s.habitType, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in [HabitType.duration, HabitType.quantity, HabitType.completion])
                ChoiceChip(
                  label: Text(
                    switch (t) {
                      HabitType.duration => s.typeDuration,
                      HabitType.quantity => s.typeQuantity,
                      HabitType.completion => s.typeCompletion,
                    },
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                ),
            ],
          ),
          if (_type != HabitType.completion) ...[
            const SizedBox(height: 20),
            TextField(
              controller: _target,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: s.target, hintText: s.targetUnitHint),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _unitAr,
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(labelText: s.unitAr, hintText: 'صفحة'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _unitEn,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(labelText: s.unitEn, hintText: 'pages'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text(s.habitIcon, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final k in habitIconKeys)
                InkWell(
                  onTap: () => setState(() => _icon = k),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _icon == k ? Color(_color).withValues(alpha: 0.18) : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _icon == k ? Color(_color) : Colors.transparent,
                        width: 1.4,
                      ),
                    ),
                    child: Icon(
                      appIcon(k),
                      size: 20,
                      color: _icon == k ? Color(_color) : c.textMuted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(s.habitColour, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final col in habitPalette)
                InkWell(
                  onTap: () => setState(() => _color = col),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(col),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == col ? c.textPrimary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(s.habitDays, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(weekdayLabel(s, d), style: const TextStyle(fontSize: 12.5)),
                  selected: _days.contains(d),
                  onSelected: (on) => setState(() {
                    if (on) {
                      _days.add(d);
                    } else {
                      _days.remove(d);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                onPressed: () => setState(() => _days = {1, 2, 3, 4, 5, 6, 7}),
                child: Text(s.habitEveryDay, style: const TextStyle(fontSize: 12)),
              ),
              TextButton(
                onPressed: () => setState(() => _days = {1, 2, 3, 4, 5}),
                child: Text(s.habitWeekdaysOnly, style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(s.save),
          ),
          if (!_isNew && (widget.habit!.key.startsWith('custom_'))) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(s.deleteHabit),
              style: OutlinedButton.styleFrom(foregroundColor: c.danger),
            ),
          ],
        ],
      ),
    );
  }
}

/// Short weekday name, Monday first, indexed by [DateTime.weekday].
String weekdayLabel(S s, int weekday) {
  const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const ar = ['إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
  return s.isArabic ? ar[weekday - 1] : en[weekday - 1];
}
