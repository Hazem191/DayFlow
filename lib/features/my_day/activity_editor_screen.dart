import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class ActivityEditorScreen extends ConsumerStatefulWidget {
  const ActivityEditorScreen({super.key, this.activityId});

  final int? activityId;

  @override
  ConsumerState<ActivityEditorScreen> createState() => _ActivityEditorScreenState();
}

class _ActivityEditorScreenState extends ConsumerState<ActivityEditorScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _notes = TextEditingController();
  final _duration = TextEditingController(text: '45');
  final _reminderOffset = TextEditingController(text: '10');

  String _category = 'study';
  int _startMin = 540;
  Recurrence _recurrence = Recurrence.daily;
  int _priority = 1;
  bool _fixed = false;
  bool _enabled = true;
  bool _reminder = false;
  DateTime _date = DateTime.now();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _startMin = nowMinutes() + 10 - (nowMinutes() + 10) % 5;
  }

  void _load(Activity a) {
    _title.text = a.title;
    _description.text = a.description;
    _notes.text = a.notes;
    _duration.text = a.durationMin.toString();
    _category = a.category;
    _startMin = a.startMin;
    _recurrence = a.recurrence;
    _priority = a.priority;
    _fixed = a.isFixed;
    _enabled = a.enabled;
    _reminder = a.reminderMin != null;
    _date = a.createdDate.isNotEmpty ? (DateTime.tryParse(a.createdDate) ?? DateTime.now()) : DateTime.now();
    _loaded = true;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _notes.dispose();
    _duration.dispose();
    _reminderOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final state = ref.watch(appStoreProvider).valueOrNull;
    final c = context.c;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    Activity? existing;
    for (final a in state.activities) {
      if (a.id == widget.activityId) existing = a;
    }
    if (existing != null && !_loaded) _load(existing);
    final isEditing = existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? s.editActivity : s.addActivity),
        actions: [
          if (isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, color: c.danger),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: s.deleteActivity,
                  message: '${s.confirmDelete}\n${s.cannotUndo}',
                  confirmLabel: s.delete,
                );
                if (ok) {
                  await ref.read(appStoreProvider.notifier).deleteActivity(existing!.id);
                  if (context.mounted) context.pop();
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 40),
        children: [
          LabeledField(
            label: s.title,
            child: TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: s.title),
            ),
          ),
          LabeledField(
            label: s.description,
            child: TextField(
              controller: _description,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: s.description),
            ),
          ),
          LabeledField(
            label: s.category,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.categories.map((cat) {
                final selected = cat.key == _category;
                final color = Color(cat.color);
                return GestureDetector(
                  onTap: () => setState(() => _category = cat.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: selected ? color.withValues(alpha: 0.18) : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: selected ? color : Colors.transparent),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(appIcon(cat.icon), size: 13, color: selected ? color : c.textMuted),
                        const SizedBox(width: 6),
                        Text(
                          cat.label(s.isArabic),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? color : c.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LabeledField(
                  label: s.startTime,
                  child: TimeField(
                    minutes: _startMin,
                    arabic: s.isArabic,
                    onChanged: (v) => setState(() => _startMin = v),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LabeledField(
                  label: '${s.duration} (${s.minutes})',
                  child: TextField(
                    controller: _duration,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(),
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [15, 30, 45, 60, 90, 120].map((m) {
              return GestureDetector(
                onTap: () => setState(() => _duration.text = m.toString()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(100)),
                  child: Text('$m ${s.minutes}', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          LabeledField(
            label: s.repeat,
            child: ChipSelector<Recurrence>(
              options: const [Recurrence.daily, Recurrence.weekdays, Recurrence.weekends, Recurrence.once],
              selected: _recurrence,
              labelOf: (r) => switch (r) {
                Recurrence.daily => s.everyDay,
                Recurrence.weekdays => s.weekdays,
                Recurrence.weekends => s.weekends,
                Recurrence.once => s.once,
              },
              onSelected: (r) => setState(() => _recurrence = r),
            ),
          ),
          if (_recurrence == Recurrence.once)
            LabeledField(
              label: s.dueDate,
              child: InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(AppRadius.field)),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 16, color: c.textMuted),
                      const SizedBox(width: 10),
                      Text(DateFormat.yMMMMd(s.isArabic ? 'ar' : 'en').format(_date)),
                    ],
                  ),
                ),
              ),
            ),
          LabeledField(
            label: s.priority,
            child: ChipSelector<int>(
              options: const [0, 1, 2],
              selected: _priority,
              labelOf: (p) => p == 2
                  ? (s.isArabic ? 'عالية' : 'High')
                  : p == 1
                      ? (s.isArabic ? 'عادية' : 'Normal')
                      : (s.isArabic ? 'منخفضة' : 'Low'),
              onSelected: (p) => setState(() => _priority = p),
            ),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _fixed,
            onChanged: (v) => setState(() => _fixed = v),
            title: Text(s.fixed, style: const TextStyle(fontSize: 14.5)),
            subtitle: Text(
              s.isArabic ? 'لا يتم تحريكه عند إصلاح الجدول' : 'Keeps its time when the schedule is recovered',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
            title: Text(s.active, style: const TextStyle(fontSize: 14.5)),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _reminder,
            onChanged: (v) => setState(() => _reminder = v),
            title: Text(s.reminder, style: const TextStyle(fontSize: 14.5)),
          ),
          if (_reminder)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
              child: Row(
                children: [
                  Text(
                    s.isArabic ? 'قبل البدء بـ (دقيقة)' : 'Minutes before start',
                    style: TextStyle(fontSize: 12.5, color: c.textMuted),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 72,
                    child: TextField(
                      controller: _reminderOffset,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
            ),
          LabeledField(
            label: s.notes,
            child: TextField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => _save(existing),
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  Future<void> _save(Activity? existing) async {
    final s = ref.read(stringsProvider);
    final title = _title.text.trim();
    if (title.isEmpty) {
      showSnack(context, s.required, error: true);
      return;
    }
    final duration = int.tryParse(_duration.text.trim()) ?? 0;
    if (duration <= 0 || duration > 720) {
      showSnack(context, s.invalidNumber, error: true);
      return;
    }
    final offset = int.tryParse(_reminderOffset.text.trim()) ?? 10;
    final activity = Activity(
      id: existing?.id ?? 0,
      title: title,
      description: _description.text.trim(),
      category: _category,
      startMin: _startMin,
      durationMin: duration,
      recurrence: _recurrence,
      priority: _priority,
      reminderMin: _reminder ? ((_startMin - offset).clamp(0, 1439)) : null,
      enabled: _enabled,
      isFixed: _fixed,
      notes: _notes.text.trim(),
      createdDate: _recurrence == Recurrence.once ? dateKey(_date) : (existing?.createdDate ?? dateKey(DateTime.now())),
      sortOrder: existing?.sortOrder ?? 0,
    );
    await ref.read(appStoreProvider.notifier).saveActivity(activity);
    if (mounted) context.pop();
  }
}
