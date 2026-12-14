import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semana8_202610/data/local_database.dart';
import 'package:semana8_202610/data/notes_repository.dart';
import 'package:semana8_202610/models/note.dart';
import 'package:semana8_202610/models/note_sort_order.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pruebas unitarias de SQLite en la máquina local sin teléfono (Tema 1, B.12).
///
/// Usa `sqflite_common_ffi` para verificar CRUD, conversión de tipos, seguridad
/// con `whereArgs`, lotes, transacciones, paginación y migración real `v1 -> v2`.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('NotesRepository (CRUD & security)', () {
    late LocalDatabase database;
    late NotesRepository repository;

    setUp(() {
      database = LocalDatabase.forTesting(path: inMemoryDatabasePath);
      repository = NotesRepository(database: database);
    });

    tearDown(() async {
      await database.close();
    });

    test('creates, reads by id, updates, and deletes a note', () async {
      final created = await repository.create(
        title: 'Bache en la 18 de Noviembre',
        content: 'Frente a la esquina de San Sebastián',
        neighborhoodId: 1,
      );

      expect(created.id, isNotNull);
      expect(created.isSynced, isFalse);
      expect(created.neighborhoodId, 1);

      final fetched = await repository.getById(created.id!);
      expect(fetched, isNotNull);
      expect(fetched!.title, 'Bache en la 18 de Noviembre');
      expect(fetched.neighborhoodId, 1);

      final didUpdate = await repository.update(
        fetched.copyWith(
          title: 'Bache reparado parcialmente',
          neighborhoodId: 2,
        ),
      );
      expect(didUpdate, isTrue);

      final afterUpdate = await repository.getById(created.id!);
      expect(afterUpdate!.title, 'Bache reparado parcialmente');
      expect(afterUpdate.neighborhoodId, 2);
      expect(afterUpdate.updatedAt, isNotNull);
      expect(afterUpdate.isSynced, isFalse);

      final didDelete = await repository.delete(created.id!);
      expect(didDelete, isTrue);
      expect(await repository.getById(created.id!), isNull);
    });

    test("whereArgs handles apostrophes (D'Angelo) and blocks SQL injection",
        () async {
      await repository.create(
        title: "Reunión con D'Angelo",
        content: 'Revisar reportes del barrio Zamora Huayco',
        neighborhoodId: 5,
      );
      await repository.create(
        title: 'Poste sin luz en Jipiro',
        content: 'Sector norte',
        neighborhoodId: 2,
      );

      // Caso 1: dato real con apóstrofo (Tema 1, Ejemplo 2)
      final apostropheMatch = await repository.getAll(query: "D'Angelo");
      expect(apostropheMatch, hasLength(1));
      expect(apostropheMatch.first.title, "Reunión con D'Angelo");

      // Caso 2: intento clásico de inyección SQL (no debe devolver registros)
      final injectionAttempt = await repository.getAll(query: "x' OR '1'='1");
      expect(injectionAttempt, isEmpty);
    });

    test('supports batch insert, pending counts, sync transaction, and pagination',
        () async {
      final baseTime = DateTime(2026, 12, 14, 17);
      final batch = List.generate(
        25,
        (i) => Note(
          title: 'Note ${i.toString().padLeft(2, '0')}',
          content: 'Details $i',
          createdAt: baseTime.add(Duration(minutes: i)),
          isSynced: false,
        ),
      );

      await repository.insertBatch(batch);

      expect(await repository.countAll(), 25);
      expect(await repository.countPending(), 25);

      // Paginación: página 1 (0..9) y página 2 (10..19)
      final page1 = await repository.getAll(
        sortOrder: NoteSortOrder.oldest,
        limit: 10,
        offset: 0,
      );
      final page2 = await repository.getAll(
        sortOrder: NoteSortOrder.oldest,
        limit: 10,
        offset: 10,
      );
      expect(page1, hasLength(10));
      expect(page2, hasLength(10));
      expect(page1.first.title, 'Note 00');
      expect(page2.first.title, 'Note 10');

      // Transacción: marcar todas como sincronizadas en una sola operación
      final syncedCount = await repository.markAllSynced();
      expect(syncedCount, 25);
      expect(await repository.countPending(), 0);
    });
  });

  group('Schema migration v1 -> v2 (Tema 1, B.9)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('week8_migration_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('upgrades in place preserving rows and adding neighborhood_id + index',
        () async {
      final dbPath = p.join(tempDir.path, 'migration_test.db');

      // 1. Crear y poblar una base en versión 1 (simula la app ya instalada)
      final dbV1Wrapper = LocalDatabase.forTesting(path: dbPath, version: 1);
      final dbV1 = await dbV1Wrapper.db;
      await dbV1.insert(NotesTable.tableName, {
        NotesTable.colTitle: 'Note created in v1',
        NotesTable.colContent: 'Must survive schema upgrade',
        NotesTable.colCreatedAt: DateTime(2026, 12, 14).millisecondsSinceEpoch,
        NotesTable.colIsSynced: 0,
      });
      await dbV1Wrapper.close();

      // 2. Reabrir el mismo archivo en versión 2 (actualización encima, sin desinstalar)
      final dbV2Wrapper = LocalDatabase.forTesting(path: dbPath, version: 2);
      final repoV2 = NotesRepository(database: dbV2Wrapper);

      // Las filas existentes se mantienen con neighborhoodId == null
      final notes = await repoV2.getAll();
      expect(notes, hasLength(1));
      expect(notes.first.title, 'Note created in v1');
      expect(notes.first.neighborhoodId, isNull);

      // Ahora sí se pueden insertar notas con la columna nueva neighborhood_id
      final v2Note = await repoV2.create(
        title: 'Note created in v2',
        content: 'With neighborhood attached',
        neighborhoodId: 3,
      );
      expect(v2Note.neighborhoodId, 3);

      // Verificar que existe el índice `idx_notes_created_at`
      final dbV2 = await dbV2Wrapper.db;
      final indexes = await dbV2.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name = ?",
        ['idx_notes_created_at'],
      );
      expect(indexes, hasLength(1));

      await dbV2Wrapper.deleteAll();
    });
  });
}
