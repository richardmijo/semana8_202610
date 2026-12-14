import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/note_sort_order.dart';

/// Contrato mínimo sobre el almacén clave-valor para facilitar pruebas unitarias.
abstract interface class KeyValueStore {
  String? getString(String key);
  bool? getBool(String key);
  Future<void> setString(String key, String value);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
}

/// Adaptador real respaldado por [SharedPreferencesWithCache].
///
/// Semana 8 (Tema 2, B.1 y B.4):
/// Usamos `SharedPreferencesWithCache` (API recomendada en `shared_preferences`
/// 2.5+) en lugar de la API clásica `SharedPreferences.getInstance()` que quedará
/// obsoleta:
/// - Lecturas síncronas después de `create()` → sin parpadeo al arrancar.
/// - `allowList` explícita → inventario cerrado de claves en un solo lugar.
class _CachedPreferencesStore implements KeyValueStore {
  _CachedPreferencesStore(this._prefs);

  final SharedPreferencesWithCache _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  bool? getBool(String key) => _prefs.getBool(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

/// Servicio y repositorio tipado para las preferencias de la aplicación.
///
/// Cuatro decisiones clave (Tema 2, B.5):
/// 1. Claves como constantes privadas (evita inconsistencias silenciosas).
/// 2. Conversión de tipos centralizada (el resto de la app usa `ThemeMode`,
///    `Locale?` y `NoteSortOrder`, nunca `String` crudos).
/// 3. Lectura tolerante a valores viejos o inesperados (`asNameMap()[...] ?? default`).
/// 4. "Idioma del teléfono" se representa eliminando la clave (`remove` → `null`).
///
/// Reglas de seguridad (Tema 2, B.8 y B.9):
/// - NUNCA guardar contraseñas, tokens ni roles/permisos aquí (archivo sin cifrar).
/// - NUNCA guardar colecciones crecientes (como notas) serializadas en JSON aquí.
class AppPreferences {
  AppPreferences._(this._store);

  /// Constructor para pruebas unitarias con un almacén en memoria.
  factory AppPreferences.forTesting(KeyValueStore store) =>
      AppPreferences._(store);

  final KeyValueStore _store;

  // --- Claves de dispositivo (se conservan al cerrar sesión) ---
  static const String _kThemeMode = 'theme_mode';
  static const String _kLocale = 'locale';
  static const String _kOnboardingSeen = 'onboarding_seen';

  // --- Claves de usuario (se borran al cerrar sesión, Tema 2 B.13) ---
  static const String _kNoteSortOrder = 'note_sort_order';

  /// Inventario cerrado de claves permitidas en caché (`allowList`).
  static const Set<String> allowedKeys = {
    _kThemeMode,
    _kLocale,
    _kOnboardingSeen,
    _kNoteSortOrder,
  };

  /// Inicializa el caché de preferencias antes de llamar a `runApp()`.
  static Future<AppPreferences> create() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: allowedKeys,
      ),
    );
    return AppPreferences._(_CachedPreferencesStore(prefs));
  }

  // --- Tema (Semana 6 + Semana 8) ---

  ThemeMode get themeMode {
    final stored = _store.getString(_kThemeMode);
    return ThemeMode.values.asNameMap()[stored] ?? ThemeMode.system;
  }

  Future<void> saveThemeMode(ThemeMode mode) =>
      _store.setString(_kThemeMode, mode.name);

  // --- Idioma (Semana 7 + Semana 8) ---

  /// `null` indica seguir el idioma configurado en el teléfono.
  Locale? get locale {
    final code = _store.getString(_kLocale);
    return code == null ? null : Locale(code);
  }

  Future<void> saveLocale(Locale? locale) => locale == null
      ? _store.remove(_kLocale)
      : _store.setString(_kLocale, locale.languageCode);

  // --- Bienvenida (preferencia booleana, Tema 2 B.7) ---

  bool get onboardingSeen => _store.getBool(_kOnboardingSeen) ?? false;

  Future<void> markOnboardingSeen() => _store.setBool(_kOnboardingSeen, true);

  /// Permite reiniciar el flujo de bienvenida desde Ajustes para pruebas en clase.
  Future<void> resetOnboarding() => _store.remove(_kOnboardingSeen);

  // --- Orden de la lista de notas (reto de la GPE, Tema 2 F) ---

  NoteSortOrder get noteSortOrder {
    final stored = _store.getString(_kNoteSortOrder);
    return NoteSortOrder.values.asNameMap()[stored] ?? NoteSortOrder.recent;
  }

  Future<void> saveNoteSortOrder(NoteSortOrder order) =>
      _store.setString(_kNoteSortOrder, order.name);

  // --- Limpieza al cerrar sesión (Tema 2 B.13 y Tema 3 B.6) ---

  /// Elimina solo las preferencias propias del usuario actual.
  /// Mantiene tema, idioma y bienvenida porque pertenecen al dispositivo.
  Future<void> clearUserData() async {
    await _store.remove(_kNoteSortOrder);
  }
}
