import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class CheatsheetsScreen extends ConsumerStatefulWidget {
  const CheatsheetsScreen({super.key});

  @override
  ConsumerState<CheatsheetsScreen> createState() => _CheatsheetsScreenState();
}

class _CheatsheetsScreenState extends ConsumerState<CheatsheetsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final sheets = ref.watch(cheatsheetsStreamProvider).value ?? [];
    final filtered = sheets.where((c) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return c.title.toLowerCase().contains(q) ||
          c.category.toLowerCase().contains(q) ||
          c.markdownContent.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Cheatsheets & Notes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddNote(context),
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('Add Note'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search formulas, SQL, OS, notes...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.menu_book_outlined,
                    title: 'No matching cheatsheets',
                    subtitle: 'Try another search term or add your own note.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (ctx, i) {
                      final sheet = filtered[i];
                      return KakshaCard(
                        onTap: () => Navigator.push(
                          ctx,
                          MaterialPageRoute(
                            builder: (_) =>
                                CheatsheetDetailScreen(cheatsheet: sheet),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(sheet.title,
                                      style: Theme.of(ctx)
                                          .textTheme
                                          .titleMedium),
                                  Text(sheet.category,
                                      style:
                                          Theme.of(ctx).textTheme.bodySmall),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                sheet.isPinned
                                    ? Icons.push_pin
                                    : Icons.push_pin_outlined,
                              ),
                              onPressed: () async {
                                final db = ref.read(appDatabaseProvider);
                                await (db.update(db.cheatsheets)
                                      ..where((c) => c.id.equals(sheet.id)))
                                    .write(CheatsheetsCompanion(
                                  isPinned: Value(!sheet.isPinned),
                                ));
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddNote(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String category = 'Personal Notes';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('New Cheatsheet / Note',
                style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: contentCtrl,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Markdown Content',
                hintText: '# Formula\n- `E = mc^2`',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  await ref.read(appDatabaseProvider).into(
                        ref.read(appDatabaseProvider).cheatsheets,
                      ).insert(
                        CheatsheetsCompanion.insert(
                          id: const Uuid().v4(),
                          title: title,
                          category: category,
                          markdownContent: contentCtrl.text,
                          updatedAt: DateTime.now().toUtc(),
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CheatsheetDetailScreen extends StatefulWidget {
  const CheatsheetDetailScreen({super.key, required this.cheatsheet});

  final Cheatsheet cheatsheet;

  @override
  State<CheatsheetDetailScreen> createState() => _CheatsheetDetailScreenState();
}

class _CheatsheetDetailScreenState extends State<CheatsheetDetailScreen> {
  bool _largeFont = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cheatsheet.title),
        actions: [
          IconButton(
            tooltip: 'Toggle Large Font',
            icon: Icon(
              _largeFont ? Icons.text_decrease : Icons.text_increase,
            ),
            onPressed: () => setState(() => _largeFont = !_largeFont),
          ),
        ],
      ),
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(_largeFont ? 1.35 : 1.0),
        ),
        child: Markdown(
          data: widget.cheatsheet.markdownContent,
          padding: const EdgeInsets.all(AppSpacing.lg),
        ),
      ),
    );
  }
}
