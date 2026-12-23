import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/models.dart';
import '../../core/state/app_store.dart';
import '../../core/widgets/widgets.dart';

class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = context.c;
    final state = ref.watch(appStoreProvider).valueOrNull;
    if (state == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    const accent = Color(0xFFE86FA6);
    final book = state.currentBook;
    final finished = state.books.where((b) => b.status == 'finished').toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.reading),
        actions: [
          IconButton(
            tooltip: s.addBook,
            onPressed: () => _addBook(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 40),
        children: [
          if (book == null)
            EmptyState(
              icon: Icons.auto_stories_rounded,
              title: s.noBooks,
              action: FilledButton(onPressed: () => _addBook(context, ref), child: Text(s.addBook)),
            )
          else
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.currentBook, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: accent)),
                  const SizedBox(height: 8),
                  Text(book.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25)),
                  if (book.author.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(book.author, style: TextStyle(fontSize: 12.5, color: c.textMuted)),
                  ],
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: book.progress,
                      minHeight: 8,
                      backgroundColor: c.surfaceAlt,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('${book.currentPage} / ${book.totalPages} ${s.pagesRead}', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                      const Spacer(),
                      Text('${(book.progress * 100).round()}%', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _logReading(context, ref, book),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.logReading),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: StatTile(label: s.pagesRead, value: '${state.pagesToday}', unit: '/ ${state.readingGoal}', icon: Icons.menu_book_rounded, accent: accent)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: s.booksCompleted, value: '${finished.length}', icon: Icons.check_circle_outline_rounded, accent: c.success)),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeader(title: s.books),
          if (state.books.isEmpty)
            EmptyState(icon: Icons.auto_stories_rounded, title: s.noBooks)
          else
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < state.books.length; i++) ...[
                    if (i > 0) Divider(color: c.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.menu_book_rounded, size: 19, color: state.books[i].status == 'finished' ? c.success : accent),
                      title: Text(state.books[i].title, style: const TextStyle(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        state.books[i].status == 'finished'
                            ? s.finished
                            : '${state.books[i].currentPage}/${state.books[i].totalPages}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                        onPressed: () async {
                          final ok = await confirmDialog(context, title: s.delete, message: s.confirmDelete, confirmLabel: s.delete);
                          if (ok) await ref.read(appStoreProvider.notifier).deleteBook(state.books[i].id);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _logReading(BuildContext context, WidgetRef ref, Book book) async {
    final s = ref.read(stringsProvider);
    final pages = TextEditingController(text: '10');
    final minutes = TextEditingController(text: '20');
    await showAppSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.logReading, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(book.title, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 18),
          LabeledField(
            label: s.pagesRead,
            child: TextField(
              controller: pages,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          LabeledField(
            label: '${s.duration} (${s.minutes})',
            child: TextField(
              controller: minutes,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          FilledButton(
            onPressed: () async {
              final p = int.tryParse(pages.text.trim()) ?? 0;
              final m = int.tryParse(minutes.text.trim()) ?? 0;
              if (p <= 0) {
                showSnack(context, s.invalidNumber, error: true);
                return;
              }
              await ref.read(appStoreProvider.notifier).logReading(book, p, m);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  Future<void> _addBook(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final title = TextEditingController();
    final author = TextEditingController();
    final pages = TextEditingController();
    await showAppSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.addBook, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 18),
          LabeledField(label: s.bookTitle, child: TextField(controller: title, textCapitalization: TextCapitalization.words)),
          LabeledField(label: s.author, child: TextField(controller: author, textCapitalization: TextCapitalization.words)),
          LabeledField(
            label: s.totalPages,
            child: TextField(
              controller: pages,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          FilledButton(
            onPressed: () async {
              if (title.text.trim().isEmpty) {
                showSnack(context, s.required, error: true);
                return;
              }
              await ref.read(appStoreProvider.notifier).saveBook(Book(
                    id: 0,
                    title: title.text.trim(),
                    author: author.text.trim(),
                    totalPages: int.tryParse(pages.text.trim()) ?? 0,
                    startDate: dateKey(DateTime.now()),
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
