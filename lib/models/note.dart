/// Constantes del esquema SQLite para la tabla de notas.
///
/// Semana 8 (Tema 1, B.3 y Sección 6.3):
/// - Un nombre de columna, un solo lugar: evita errores silenciosos al repetir
///   textos en CREATE TABLE, toMap, fromMap, query y orderBy.
/// - Convención: tablas en plural y minúsculas; columnas en snake_case;
///   propiedades Dart en camelCase. La traducción vive solo en toMap/fromMap.
abstract final class NotesTable {
  static const String tableName = 'notes';

  static const String colId = 'id';
  static const String colTitle = 'title';
  static const String colContent = 'content';
  static const String colCreatedAt = 'created_at';
  static const String colUpdatedAt = 'updated_at';
  static const String colIsSynced = 'is_synced';

  /// Columna agregada en la versión 2 de la base (migración en onUpgrade).
  static const String colNeighborhoodId = 'neighborhood_id';
}

/// Modelo inmutable de dominio para una nota de campo local.
///
/// Sabe convertirse a `Map<String, Object?>` (formato que espera sqflite) y
/// reconstruirse desde una fila devuelta por SQLite.
class Note {
  const Note({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    this.isSynced = false,
    this.neighborhoodId,
  });

  /// Es `null` hasta que SQLite asigna un identificador con AUTOINCREMENT.
  final int? id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Bandera para estrategias "sin conexión primero" (Tema 3, B.8):
  /// `false` indica que falta enviarla al servidor.
  final bool isSynced;

  /// Identificador opcional del barrio (agregado en la migración v2).
  final int? neighborhoodId;

  /// Convierte la instancia de Dart a un mapa compatible con SQLite.
  ///
  /// Reglas clave de `sqflite`:
  /// 1. Solo admite: `int`, `num`, `String`, `Uint8List` y `null`.
  /// 2. `DateTime` se guarda como entero (`millisecondsSinceEpoch`).
  /// 3. `bool` se guarda como `1` (`true`) o `0` (`false`).
  /// 4. Cuando `id == null`, se omite la clave para que SQLite genere el id.
  Map<String, Object?> toMap() => {
        if (id != null) NotesTable.colId: id,
        NotesTable.colTitle: title,
        NotesTable.colContent: content,
        NotesTable.colCreatedAt: createdAt.millisecondsSinceEpoch,
        NotesTable.colUpdatedAt: updatedAt?.millisecondsSinceEpoch,
        NotesTable.colIsSynced: isSynced ? 1 : 0,
        NotesTable.colNeighborhoodId: neighborhoodId,
      };

  /// Reconstruye una [Note] desde una fila devuelta por `db.query(...)`.
  factory Note.fromMap(Map<String, Object?> map) => Note(
        id: map[NotesTable.colId] as int?,
        title: map[NotesTable.colTitle] as String,
        content: (map[NotesTable.colContent] as String?) ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          map[NotesTable.colCreatedAt] as int,
        ),
        updatedAt: map[NotesTable.colUpdatedAt] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                map[NotesTable.colUpdatedAt] as int,
              ),
        isSynced: (map[NotesTable.colIsSynced] as int) == 1,
        neighborhoodId: map[NotesTable.colNeighborhoodId] as int?,
      );

  /// Devuelve una copia modificada preservando la inmutabilidad del modelo.
  ///
  /// Las banderas `clearUpdatedAt` y `clearNeighborhoodId` permiten limpiar
  /// explícitamente campos opcionales a `null`.
  Note copyWith({
    int? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearUpdatedAt = false,
    bool? isSynced,
    int? neighborhoodId,
    bool clearNeighborhoodId = false,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
      isSynced: isSynced ?? this.isSynced,
      neighborhoodId: clearNeighborhoodId
          ? null
          : (neighborhoodId ?? this.neighborhoodId),
    );
  }

  /// Fecha más reciente de actividad (última modificación o fecha de creación).
  DateTime get lastActivityAt => updatedAt ?? createdAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Note &&
        other.id == id &&
        other.title == title &&
        other.content == content &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.isSynced == isSynced &&
        other.neighborhoodId == neighborhoodId;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        content,
        createdAt,
        updatedAt,
        isSynced,
        neighborhoodId,
      );
}
