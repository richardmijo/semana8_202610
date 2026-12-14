import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semana8_202610/data/app_preferences.dart';
import 'package:semana8_202610/data/local_database.dart';
import 'package:semana8_202610/data/notes_repository.dart';
import 'package:semana8_202610/data/session_manager.dart';
import 'package:semana8_202610/models/note_sort_order.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Almacén clave-valor en memoria para probar [AppPreferences] de forma aislada.
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _values = {};

  @override
  bool? getBool(String key) => _values[key] as bool?;

  @override
  String? getString(String key) => _values[key] as String?;

  @override
  Future<void> remove(String key) async => _values.remove(key);

  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;
}

/// Almacén seguro en memoria para probar [SessionManager] sin Keychain/Keystore.
class InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _secrets = {};

  @override
  Future<void> delete({required String key}) async => _secrets.remove(key);

  @override
  Future<String?> read({required String key}) async => _secrets[key];

  @override
  Future<void> write({required String key, required String? value}) async {
    if (value == null) {
      _secrets.remove(key);
    } else {
      _secrets[key] = value;
    }
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('AppPreferences (Tema 2)', () {
    test('defaults follow OS settings and tolerate legacy/corrupted values',
        () async {
      final store = InMemoryKeyValueStore();
      final preferences = AppPreferences.forTesting(store);

      expect(preferences.themeMode, ThemeMode.system);
      expect(preferences.locale, isNull);
      expect(preferences.onboardingSeen, isFalse);
      expect(preferences.noteSortOrder, NoteSortOrder.recent);

      // Si una versión anterior guardó un valor desconocido, cae en el valor seguro.
      await store.setString('theme_mode', 'legacy_invalid_value');
      expect(preferences.themeMode, ThemeMode.system);
    });

    test('persists theme, locale (null removes key), onboarding, and sort order',
        () async {
      final preferences = AppPreferences.forTesting(InMemoryKeyValueStore());

      await preferences.saveThemeMode(ThemeMode.dark);
      await preferences.saveLocale(const Locale('en'));
      await preferences.markOnboardingSeen();
      await preferences.saveNoteSortOrder(NoteSortOrder.title);

      expect(preferences.themeMode, ThemeMode.dark);
      expect(preferences.locale, const Locale('en'));
      expect(preferences.onboardingSeen, isTrue);
      expect(preferences.noteSortOrder, NoteSortOrder.title);

      // Volver a "idioma del teléfono" borra la clave (`null`)
      await preferences.saveLocale(null);
      expect(preferences.locale, isNull);
    });
  });

  group('SessionManager & sign-out wipe (Tema 3 · LOPDP)', () {
    test('signOut wipes token, DB, and user prefs while keeping device prefs',
        () async {
      final preferences = AppPreferences.forTesting(InMemoryKeyValueStore());
      final database = LocalDatabase.forTesting(path: inMemoryDatabasePath);
      final repository = NotesRepository(database: database);
      final sessionManager = SessionManager(
        secureStore: InMemorySecureStore(),
      );

      await preferences.saveThemeMode(ThemeMode.dark);
      await preferences.saveLocale(const Locale('es'));
      await preferences.saveNoteSortOrder(NoteSortOrder.oldest);
      await sessionManager.saveToken('secret_jwt_123');
      await repository.create(
        title: 'Confidential draft',
        content: 'Field details',
      );

      expect(await sessionManager.hasActiveSession(), isTrue);
      expect(await repository.countAll(), 1);

      await sessionManager.signOut(
        database: database,
        preferences: preferences,
      );

      // Token eliminado
      expect(await sessionManager.hasActiveSession(), isFalse);
      expect(await sessionManager.readToken(), isNull);
      // Base recreada vacía
      expect(await repository.countAll(), 0);
      // Preferencia de usuario reiniciada; preferencias de dispositivo intactas
      expect(preferences.noteSortOrder, NoteSortOrder.recent);
      expect(preferences.themeMode, ThemeMode.dark);
      expect(preferences.locale, const Locale('es'));

      await database.close();
    });
  });
}
