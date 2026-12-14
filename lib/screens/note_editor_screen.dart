import 'package:material_ui/material_ui.dart';

import '../data/notes_repository.dart';
import '../l10n/app_strings.dart';
import '../models/neighborhood.dart';
import '../models/note.dart';

/// Pantalla única para crear o editar una nota.
///
/// Semana 8 (Tema 1, F):
/// - Si `widget.note == null`, crea un registro nuevo; si no, actualiza el existente.
/// - `_isSaving` desactiva el botón durante el `await` para evitar duplicados por doble toque.
/// - Comprueba el booleano devuelto por `update(...)` (filas afectadas == 1).
/// - Verifica `mounted` antes de usar `context` después de cada operación asíncrona.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    required this.repository,
    this.note,
  });

  final NotesRepository repository;
  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  int? _neighborhoodId;
  bool _isSaving = false;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );
    _neighborhoodId = widget.note?.neighborhoodId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final strings = AppStrings.of(context);
    try {
      final original = widget.note;
      if (original == null) {
        await widget.repository.create(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          neighborhoodId: _neighborhoodId,
        );
      } else {
        final edited = original.copyWith(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          neighborhoodId: _neighborhoodId,
          clearNeighborhoodId: _neighborhoodId == null,
        );
        final updated = await widget.repository.update(edited);
        if (!updated) throw StateError(strings.noteNoLongerExists);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.failedToSave(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? strings.editNoteTitle : strings.createNoteTitle,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: strings.titleLabel,
                hintText: strings.titleHint,
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return strings.titleRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _neighborhoodId,
              decoration: InputDecoration(
                labelText: strings.neighborhoodLabel,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(strings.noNeighborhood),
                ),
                for (final neighborhood in lojaNeighborhoods)
                  DropdownMenuItem<int?>(
                    value: neighborhood.id,
                    child: Text(neighborhood.name),
                  ),
              ],
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _neighborhoodId = value),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contentController,
              minLines: 5,
              maxLines: 10,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: strings.contentLabel,
                hintText: strings.contentHint,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.editSyncNotice,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? strings.saving : strings.save),
            ),
          ],
        ),
      ),
    );
  }
}
