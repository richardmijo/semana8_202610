import 'package:material_ui/material_ui.dart';

import '../data/app_preferences.dart';
import '../data/notes_repository.dart';
import '../data/session_manager.dart';
import '../l10n/app_strings.dart';
import '../models/neighborhood.dart';
import '../models/note.dart';
import '../models/note_sort_order.dart';
import 'note_editor_screen.dart';
import 'settings_screen.dart';

/// Instantánea inmutable del estado cargado en la pantalla principal.
class _NotesSnapshot {
  const _NotesSnapshot({
    required this.notes,
    required this.totalCount,
    required this.pendingCount,
  });

  final List<Note> notes;
  final int totalCount;
  final int pendingCount;

  bool get hasMore => notes.length < totalCount;
}

/// Pantalla principal de notas locales.
///
/// Semana 8 (Tema 1, B.10 y B.11):
/// - NO importa `sqflite`, `shared_preferences` ni `flutter_secure_storage`.
/// - El `Future` de carga vive en el estado y se renueva en `_reload()`,
///   NUNCA dentro de `build()`.
/// - Maneja los 4 estados clásicos: cargando, error, vacío y con datos.
/// - Usa `ValueKey(note.id)` en `Dismissible` (lección de keys, Semana 2).
class NotesScreen extends StatefulWidget {
  const NotesScreen({
    super.key,
    required this.preferences,
    required this.repository,
    required this.sessionManager,
  });

  final AppPreferences preferences;
  final NotesRepository repository;
  final SessionManager sessionManager;

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  static const int _pageSize = 20;

  final TextEditingController _searchController = TextEditingController();

  late NoteSortOrder _sortOrder;
  late Future<_NotesSnapshot> _notesFuture;

  String _searchQuery = '';
  int _currentLimit = _pageSize;

  @override
  void initState() {
    super.initState();
    // Lectura síncrona gracias a SharedPreferencesWithCache (sin parpadeo).
    _sortOrder = widget.preferences.noteSortOrder;
    _notesFuture = _fetchSnapshot();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<_NotesSnapshot> _fetchSnapshot() async {
    final notes = await widget.repository.getAll(
      query: _searchQuery,
      sortOrder: _sortOrder,
      limit: _currentLimit,
      offset: 0,
    );
    final totalCount = await widget.repository.countAll(query: _searchQuery);
    final pendingCount = await widget.repository.countPending();
    return _NotesSnapshot(
      notes: notes,
      totalCount: totalCount,
      pendingCount: pendingCount,
    );
  }

  void _reload({bool resetPagination = false}) {
    setState(() {
      if (resetPagination) _currentLimit = _pageSize;
      _notesFuture = _fetchSnapshot();
    });
  }

  void _onSearchChanged(String value) {
    _searchQuery = value;
    _reload(resetPagination: true);
  }

  Future<void> _onSortOrderChanged(NoteSortOrder newOrder) async {
    if (newOrder == _sortOrder) return;
    _sortOrder = newOrder;
    await widget.preferences.saveNoteSortOrder(newOrder);
    if (!mounted) return;
    _reload(resetPagination: true);
  }

  Future<void> _openEditor([Note? note]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => NoteEditorScreen(
          note: note,
          repository: widget.repository,
        ),
      ),
    );
    if (saved == true && mounted) {
      _reload();
    }
  }

  Future<void> _openSettings() async {
    final dataChanged = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SettingsScreen(
          preferences: widget.preferences,
          repository: widget.repository,
          sessionManager: widget.sessionManager,
        ),
      ),
    );
    if (!mounted) return;
    // Al cerrar sesión, `noteSortOrder` puede volver a su valor por defecto.
    final updatedOrder = widget.preferences.noteSortOrder;
    if (dataChanged == true || updatedOrder != _sortOrder) {
      _sortOrder = updatedOrder;
      _reload(resetPagination: true);
    }
  }

  Future<void> _deleteNote(Note note) async {
    final id = note.id;
    if (id == null) return;
    await widget.repository.delete(id);
    if (!mounted) return;
    _reload();

    final strings = AppStrings.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.noteDeleted),
          action: SnackBarAction(
            label: strings.undo,
            onPressed: () async {
              await widget.repository.reinsert(note);
              if (mounted) _reload();
            },
          ),
        ),
      );
  }

  Future<void> _markAllSynced() async {
    final updatedCount = await widget.repository.markAllSynced();
    if (!mounted) return;
    _reload();
    if (updatedCount > 0) {
      final strings = AppStrings.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.markedSyncedCount(updatedCount))),
      );
    }
  }

  void _loadMore() {
    setState(() {
      _currentLimit += _pageSize;
      _notesFuture = _fetchSnapshot();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.myNotes),
        actions: [
          PopupMenuButton<NoteSortOrder>(
            tooltip: strings.sortBy,
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sortOrder,
            onSelected: _onSortOrderChanged,
            itemBuilder: (_) => [
              for (final option in NoteSortOrder.values)
                CheckedPopupMenuItem<NoteSortOrder>(
                  value: option,
                  checked: option == _sortOrder,
                  child: Text(strings.sortOrderLabel(option)),
                ),
            ],
          ),
          IconButton(
            tooltip: strings.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: strings.newNote,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: strings.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<_NotesSnapshot>(
              future: _notesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        strings.failedToReadNotes(snapshot.error!),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                return Column(
                  children: [
                    _SyncBanner(
                      pendingCount: data.pendingCount,
                      onMarkSynced: _markAllSynced,
                    ),
                    Expanded(
                      child: data.notes.isEmpty
                          ? _EmptyNotesView(
                              hasQuery: _searchQuery.trim().isNotEmpty,
                            )
                          : ListView.separated(
                              itemCount:
                                  data.notes.length + (data.hasMore ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                if (index == data.notes.length) {
                                  return Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        Text(
                                          strings.showingOf(
                                            data.notes.length,
                                            data.totalCount,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        const SizedBox(height: 8),
                                        OutlinedButton(
                                          onPressed: _loadMore,
                                          child: Text(strings.loadMoreNotes),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                final note = data.notes[index];
                                return _NoteListItem(
                                  note: note,
                                  onTap: () => _openEditor(note),
                                  onDelete: () => _deleteNote(note),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({
    required this.pendingCount,
    required this.onMarkSynced,
  });

  final int pendingCount;
  final VoidCallback onMarkSynced;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final hasPending = pendingCount > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: hasPending
          ? colorScheme.secondaryContainer
          : colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(
            hasPending
                ? Icons.cloud_upload_outlined
                : Icons.cloud_done_outlined,
            size: 18,
            color: hasPending
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hasPending
                  ? strings.pendingNotesCount(pendingCount)
                  : strings.allNotesSynced,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: hasPending
                        ? colorScheme.onSecondaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          if (hasPending)
            TextButton(
              onPressed: onMarkSynced,
              child: Text(strings.markSynced),
            ),
        ],
      ),
    );
  }
}

class _EmptyNotesView extends StatelessWidget {
  const _EmptyNotesView({required this.hasQuery});

  final bool hasQuery;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasQuery ? Icons.search_off_rounded : Icons.note_alt_outlined,
              size: 56,
              color: colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              hasQuery ? strings.noSearchResults : strings.emptyNotesTitle,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (!hasQuery) ...[
              const SizedBox(height: 6),
              Text(
                strings.emptyNotesSubtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoteListItem extends StatelessWidget {
  const _NoteListItem({
    required this.note,
    required this.onTap,
    required this.onDelete,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final neighborhoodName = neighborhoodNameById(note.neighborhoodId);

    return Dismissible(
      key: ValueKey(note.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        color: colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(
          note.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (note.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  note.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _formatDate(note.lastActivityAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                if (neighborhoodName != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      neighborhoodName,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        trailing: Tooltip(
          message: note.isSynced ? strings.syncedLabel : strings.pendingLabel,
          child: Icon(
            note.isSynced ? Icons.cloud_done : Icons.cloud_off,
            size: 20,
            color: note.isSynced ? colorScheme.primary : colorScheme.outline,
          ),
        ),
      ),
    );
  }
}
