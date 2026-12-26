import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/note_model.dart';
import '../../providers/note_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import 'note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<NoteProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final noteProvider = context.watch<NoteProvider>();
    final notes = noteProvider.filteredNotes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan (Notes)'),
        actions: [
          IconButton(
            icon: Icon(
              noteProvider.isGridView
                  ? Icons.view_list_rounded
                  : Icons.grid_view_rounded,
            ),
            onPressed: noteProvider.toggleViewMode,
          ),
          PopupMenuButton<NoteSortOption>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: noteProvider.setSortOption,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: NoteSortOption.updatedDesc,
                child: Text('Terakhir Diperbarui'),
              ),
              PopupMenuItem(
                value: NoteSortOption.createdDesc,
                child: Text('Terbaru Dibuat'),
              ),
              PopupMenuItem(
                value: NoteSortOption.titleAsc,
                child: Text('Judul (A-Z)'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NoteEditorScreen()),
        ),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: TextField(
              controller: _searchController,
              onChanged: noteProvider.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Cari catatan...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: noteProvider.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          noteProvider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (noteProvider.categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: noteProvider.selectedCategoryId == null,
                      onSelected: (_) => noteProvider.setCategoryFilter(null),
                    ),
                  ),
                  for (final cat in noteProvider.categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.name),
                        selected: noteProvider.selectedCategoryId == cat.id,
                        onSelected: (_) =>
                            noteProvider.setCategoryFilter(cat.id),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: notes.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.sticky_note_2_outlined,
                    title: 'Belum ada catatan',
                    subtitle:
                        'Simpan ide cepat, rangkuman materi, atau informasi penting secara lokal.',
                    actionLabel: 'Buat Catatan',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NoteEditorScreen(),
                      ),
                    ),
                  )
                : noteProvider.isGridView
                    ? GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.88,
                        ),
                        itemCount: notes.length,
                        itemBuilder: (context, index) => _NoteCard(
                          note: notes[index],
                          categoryName: noteProvider
                              .getCategoryById(notes[index].categoryId)
                              ?.name,
                          onTap: () => _openEditor(context, notes[index]),
                          onTogglePin: () =>
                              noteProvider.togglePin(notes[index]),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                        itemCount: notes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => _NoteCard(
                          note: notes[index],
                          categoryName: noteProvider
                              .getCategoryById(notes[index].categoryId)
                              ?.name,
                          isList: true,
                          onTap: () => _openEditor(context, notes[index]),
                          onTogglePin: () =>
                              noteProvider.togglePin(notes[index]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, NoteModel note) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(existingNote: note)),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final NoteModel note;
  final String? categoryName;
  final bool isList;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;

  const _NoteCard({
    required this.note,
    this.categoryName,
    this.isList = false,
    required this.onTap,
    required this.onTogglePin,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasCustomColor =
        note.colorHex != null && note.colorHex!.toUpperCase() != '#FFFFFF';
    final cardColor = hasCustomColor
        ? (isDark
            ? AppColors.fromHex(note.colorHex).withValues(alpha: 0.2)
            : AppColors.fromHex(note.colorHex))
        : theme.cardTheme.color;

    return Card(
      color: cardColor,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      maxLines: isList ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: onTogglePin,
                    borderRadius: BorderRadius.circular(12),
                    child: Icon(
                      note.isPinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      size: 18,
                      color: note.isPinned
                          ? theme.colorScheme.primary
                          : theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (isList)
                Text(
                  note.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                )
              else
                Expanded(
                  child: Text(
                    note.content,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (categoryName != null)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          categoryName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  const SizedBox(width: 6),
                  Text(
                    DateFormatter.shortDate(note.updatedAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color
                          ?.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}