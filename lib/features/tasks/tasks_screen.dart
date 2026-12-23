import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tasks),
        actions: [
          IconButton(
            onPressed: () => _add(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: state.tasks.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: EmptyState(
                icon: Icons.checklist_rounded,
                title: s.noTasks,
                action: FilledButton(onPressed: () => _add(context, ref), child: Text(s.addTask)),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 40),
              children: [
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: [
                      for (var i = 0; i < state.tasks.length; i++) ...[
                        if (i > 0) Divider(color: c.border, height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: IconButton(
                            icon: Icon(Icons.radio_button_unchecked_rounded, size: 20, color: c.textMuted),
                            onPressed: () => ref.read(appStoreProvider.notifier).toggleTask(state.tasks[i]),
                          ),
                          title: Text(state.tasks[i].title, style: const TextStyle(fontSize: 14)),
                          subtitle: state.tasks[i].dueDate == null
                              ? null
                              : Text(state.tasks[i].dueDate!, style: const TextStyle(fontSize: 11)),
                          trailing: IconButton(
                            icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                            onPressed: () => ref.read(appStoreProvider.notifier).deleteTask(state.tasks[i].id),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addTask),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final controller = TextEditingController();
    await showAppSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.addTask, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: s.taskTitle),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              await ref.read(appStoreProvider.notifier).saveTask(Task(
                    id: 0,
                    title: text,
                    createdDate: dateKey(DateTime.now()),
                    dueDate: dateKey(DateTime.now()),
                  ));
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }
}
