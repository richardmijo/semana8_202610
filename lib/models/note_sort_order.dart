import 'note.dart';

/// Criterio de ordenación de la lista de notas (persistido en preferencias).
///
/// Semana 8 (Tema 2, F):
/// Se guarda como `order.name` ('recent', 'oldest', 'title') y se traduce a SQL
/// desde un conjunto cerrado de valores fijos.
enum NoteSortOrder {
  recent,
  oldest,
  title,
}

/// Traduce cada opción del enum a una cláusula `ORDER BY` segura.
///
/// Importante: `orderBy` en SQLite NO admite marcadores `?` como `whereArgs`.
/// Usar un `enum` en lugar de texto libre evita cualquier riesgo de inyección SQL.
extension NoteSortOrderSql on NoteSortOrder {
  String get sqlClause => switch (this) {
        NoteSortOrder.recent =>
          'COALESCE(${NotesTable.colUpdatedAt}, ${NotesTable.colCreatedAt}) DESC',
        NoteSortOrder.oldest => '${NotesTable.colCreatedAt} ASC',
        NoteSortOrder.title => '${NotesTable.colTitle} COLLATE NOCASE ASC',
      };
}
