import 'package:sqflite/sqflite.dart';

import '../models/note.dart';
import '../models/note_sort_order.dart';
import 'local_database.dart';

/// Repositorio de notas: única fuente de verdad local para las pantallas.
///
/// Semana 8 (Tema 1, B.10 y Sección 6.3):
/// Ningún archivo en `lib/screens/` importa `sqflite`. Las pantallas solo
/// interactúan con este repositorio y el modelo [Note], desacoplando la UI
/// del motor de base de datos.
class NotesRepository {
  NotesRepository({LocalDatabase? database})
      : _database = database ?? LocalDatabase.instance;

  final LocalDatabase _database;

  /// Expone la instancia de [LocalDatabase] asociada (útil al cerrar sesión).
  LocalDatabase get database => _database;

  /// Consulta notas con búsqueda segura (`whereArgs`), orden configurable y
  /// paginación (`limit` / `offset`).
  ///
  /// Regla innegociable (Tema 1, B.7):
  /// JAMÁS interpolar texto del usuario dentro de `where`. Los valores siempre
  /// se pasan aparte en `whereArgs` con marcadores `?`. Así se evita la
  /// inyección SQL (`x' OR '1'='1`) y errores de sintaxis con apóstrofos reales
  /// (por ejemplo, `Reunión con D'Angelo`).
  Future<List<Note>> getAll({
    String query = '',
    NoteSortOrder sortOrder = NoteSortOrder.recent,
    int limit = 20,
    int offset = 0,
  }) async {
    final db = await _database.db;
    final trimmed = query.trim();
    final hasQuery = trimmed.isNotEmpty;

    final rows = await db.query(
      NotesTable.tableName,
      where: hasQuery
          ? '${NotesTable.colTitle} LIKE ? OR ${NotesTable.colContent} LIKE ?'
          : null,
      // Los comodines `%` van en el valor de `whereArgs`, nunca en el SQL.
      whereArgs: hasQuery ? ['%$trimmed%', '%$trimmed%'] : null,
      orderBy: sortOrder.sqlClause,
      limit: limit,
      offset: offset,
    );

    return [for (final row in rows) Note.fromMap(row)];
  }

  /// Obtiene una nota por su identificador, o `null` si no existe.
  Future<Note?> getById(int id) async {
    final db = await _database.db;
    final rows = await db.query(
      NotesTable.tableName,
      where: '${NotesTable.colId} = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Note.fromMap(rows.first);
  }

  /// Inserta una nueva nota y devuelve el modelo con el `id` asignado por SQLite.
  ///
  /// Nota didáctica: `db.insert(...)` devuelve el `id` (`int`), NO la `Note`.
  /// El repositorio arma el objeto definitivo con `copyWith(id: id)`.
  Future<Note> create({
    required String title,
    required String content,
    int? neighborhoodId,
  }) async {
    final db = await _database.db;
    final draft = Note(
      title: title,
      content: content,
      createdAt: DateTime.now(),
      isSynced: false,
      neighborhoodId: neighborhoodId,
    );
    final id = await db.insert(NotesTable.tableName, draft.toMap());
    return draft.copyWith(id: id);
  }

  /// Reinserta una nota recién eliminada (para la acción "Deshacer"),
  /// conservando sus fechas, barrio, estado de sincronización y su `id`.
  Future<Note> reinsert(Note note) async {
    final db = await _database.db;
    final id = await db.insert(
      NotesTable.tableName,
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return note.copyWith(id: id);
  }

  /// Actualiza una nota existente y la marca como pendiente (`isSynced = false`).
  ///
  /// Devuelve `true` solo si se afectó exactamente 1 fila, evitando errores
  /// silenciosos si la nota fue eliminada antes de guardar.
  Future<bool> update(Note note) async {
    if (note.id == null) {
      throw ArgumentError('Cannot update a note without an id.');
    }
    final db = await _database.db;
    final updated = note.copyWith(
      updatedAt: DateTime.now(),
      isSynced: false,
    );
    final affectedRows = await db.update(
      NotesTable.tableName,
      updated.toMap(),
      where: '${NotesTable.colId} = ?',
      whereArgs: [note.id],
    );
    return affectedRows == 1;
  }

  /// Elimina físicamente una nota por su `id`.
  ///
  /// Advertencia (Tema 1, B.6): nunca llamar a `db.delete(table)` sin `where`,
  /// porque borraría toda la tabla sin confirmación.
  Future<bool> delete(int id) async {
    final db = await _database.db;
    final deletedRows = await db.delete(
      NotesTable.tableName,
      where: '${NotesTable.colId} = ?',
      whereArgs: [id],
    );
    return deletedRows == 1;
  }

  /// Cuenta cuántas notas faltan por sincronizar usando `rawQuery` con `?`.
  Future<int> countPending() async {
    final db = await _database.db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM ${NotesTable.tableName} '
      'WHERE ${NotesTable.colIsSynced} = ?',
      [0],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Cuenta el total de notas que cumplen el filtro actual (para paginación).
  Future<int> countAll({String query = ''}) async {
    final db = await _database.db;
    final trimmed = query.trim();
    final hasQuery = trimmed.isNotEmpty;
    final result = await db.rawQuery(
      hasQuery
          ? 'SELECT COUNT(*) FROM ${NotesTable.tableName} '
              'WHERE ${NotesTable.colTitle} LIKE ? OR ${NotesTable.colContent} LIKE ?'
          : 'SELECT COUNT(*) FROM ${NotesTable.tableName}',
      hasQuery ? ['%$trimmed%', '%$trimmed%'] : null,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Marca todas las notas pendientes como sincronizadas dentro de una transacción.
  ///
  /// Dos lecciones clave (Tema 1, B.8 y Ejemplo 5):
  /// 1. Una sola sentencia SQL evita un bucle de N llamadas `update`.
  /// 2. Dentro de `db.transaction((txn) ...)`, SIEMPRE se usa `txn` y NUNCA `db`;
  ///    usar `db` adentro produce un bloqueo mutuo (deadlock).
  Future<int> markAllSynced() async {
    final db = await _database.db;
    return db.transaction((txn) async {
      return txn.update(
        NotesTable.tableName,
        {NotesTable.colIsSynced: 1},
        where: '${NotesTable.colIsSynced} = ?',
        whereArgs: [0],
      );
    });
  }

  /// Inserta múltiples notas en un solo lote (`Batch`) para maximizar eficiencia
  /// al cargar listas grandes o respuestas de una API (Tema 1, B.8 y Tema 3, B.7).
  Future<void> insertBatch(List<Note> notes) async {
    if (notes.isEmpty) return;
    final db = await _database.db;
    final batch = db.batch();
    for (final note in notes) {
      batch.insert(NotesTable.tableName, note.toMap());
    }
    await batch.commit(noResult: true);
  }
}
