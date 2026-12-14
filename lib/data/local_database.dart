import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note.dart';

/// Encargada única de abrir, versionar, migrar y eliminar la base SQLite local.
///
/// Semana 8 (Tema 1, B.1, B.9, B.13 y Tema 3, F):
/// Tres decisiones de diseño que conviene explicar en clase:
/// 1. Instancia única (`LocalDatabase.instance`): evita abrir varias conexiones
///    simultáneas al mismo archivo y previene bloqueos.
/// 2. Se guarda el `Future<Database>` (`_opening`), NO el `Database` ya abierto:
///    si dos pantallas piden la base a la vez, ambas esperan la misma apertura.
/// 3. `onConfigure` activa `PRAGMA foreign_keys = ON` en cada conexión.
class LocalDatabase {
  LocalDatabase._([this._customPath, int? version])
      : _version = version ?? currentVersion;

  /// Instancia compartida por toda la aplicación.
  static final LocalDatabase instance = LocalDatabase._();

  /// Constructor para pruebas unitarias (por ejemplo, con `inMemoryDatabasePath`
  /// o archivos temporales y una versión específica para probar migraciones).
  factory LocalDatabase.forTesting({
    required String path,
    int version = currentVersion,
  }) {
    return LocalDatabase._(path, version);
  }

  static const String fileName = 'reporta_loja.db';

  /// Historial de versiones del esquema:
  /// - v1: tabla `notes` inicial (id, title, content, created_at, updated_at, is_synced).
  /// - v2: agrega columna `neighborhood_id` e índice `idx_notes_created_at`.
  ///
  /// Reglas de oro de migración:
  /// - Cada cambio de esquema sube `currentVersion` en 1.
  /// - Nunca se edita una migración que ya llegó a otros teléfonos.
  /// - En `onUpgrade` se usan bloques `if` independientes (nunca `else if`).
  static const int currentVersion = 2;

  final String? _customPath;
  final int _version;

  Future<Database>? _opening;

  /// Devuelve la conexión lista; si aún no se abrió, inicia una sola apertura.
  Future<Database> get db => _opening ??= _open();

  Future<String> _resolvePath() async {
    if (_customPath != null) return _customPath;
    return join(await getDatabasesPath(), fileName);
  }

  Future<Database> _open() async {
    final dbPath = await _resolvePath();
    return openDatabase(
      dbPath,
      version: _version,
      onConfigure: (db) async {
        // SQLite desactiva la verificación de claves foráneas por defecto.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        // Estrategia de camino único: una base nueva recorre las mismas
        // migraciones que una base vieja hasta alcanzar `version`.
        // Regla crítica: SIEMPRE hacer `await` dentro de `onCreate`.
        final batch = db.batch();
        createNotesV1(batch);
        if (version >= 2) migrateV2(batch);
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Bloques `if` independientes para que un salto v1 -> v3 ejecute v2 y v3.
        final batch = db.batch();
        if (oldVersion < 2 && newVersion >= 2) migrateV2(batch);
        // if (oldVersion < 3 && newVersion >= 3) migrateV3(batch);
        await batch.commit(noResult: true);
      },
    );
  }

  /// Esquema versión 1: crea la tabla inicial `notes`.
  static void createNotesV1(Batch batch) {
    batch.execute('''
      CREATE TABLE ${NotesTable.tableName} (
        ${NotesTable.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${NotesTable.colTitle} TEXT NOT NULL,
        ${NotesTable.colContent} TEXT NOT NULL DEFAULT '',
        ${NotesTable.colCreatedAt} INTEGER NOT NULL,
        ${NotesTable.colUpdatedAt} INTEGER,
        ${NotesTable.colIsSynced} INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Migración versión 2: agrega `neighborhood_id` e índice en `created_at`.
  ///
  /// - `ALTER TABLE ... ADD COLUMN` conserva todas las notas que el usuario ya
  ///   tenía; las filas anteriores quedan con `neighborhood_id = NULL`.
  /// - `CREATE INDEX` acelera consultas ordenadas cuando hay miles de registros.
  static void migrateV2(Batch batch) {
    batch.execute(
      'ALTER TABLE ${NotesTable.tableName} '
      'ADD COLUMN ${NotesTable.colNeighborhoodId} INTEGER',
    );
    batch.execute(
      'CREATE INDEX idx_notes_created_at '
      'ON ${NotesTable.tableName} (${NotesTable.colCreatedAt})',
    );
  }

  /// Cierra la conexión abierta (útil en pruebas o antes de borrar la base).
  Future<void> close() async {
    final pending = _opening;
    _opening = null;
    if (pending != null) {
      final opened = await pending;
      await opened.close();
    }
  }

  /// Borra por completo el archivo de base de datos local (p. ej. al cerrar sesión).
  ///
  /// Semana 8 (Tema 1, B.13 y Tema 3, B.6):
  /// Siempre usar `deleteDatabase(path)` y NUNCA `File(path).delete()`, ya que
  /// SQLite mantiene archivos auxiliares (`-journal` / `-wal`) junto al principal.
  Future<void> deleteAll() async {
    final dbPath = await _resolvePath();
    await close();
    if (dbPath != inMemoryDatabasePath) {
      await deleteDatabase(dbPath);
    }
  }
}
