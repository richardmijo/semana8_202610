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
/// 1. Claves como constantes privadas (evita inconsistencias silenciosas).
/// 2. Conversión de tipos centralizada (el resto de la app usa `ThemeMode`,
///    `Locale?` y `NoteSortOrder`, nunca `String` crudos).
/// 3. Lectura tolerante a valores viejos o inesperados (`asNameMap()[...] ?? default`).
/// 4. "Idioma del teléfono" se representa eliminando la clave (`remove` → `null`).
///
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

  bool get onboardingSeen => _store.getBool(_kOnboardingSeen) ?? false;

  Future<void> markOnboardingSeen() => _store.setBool(_kOnboardingSeen, true);

  /// Permite reiniciar el flujo de bienvenida desde Ajustes para pruebas en clase.
  Future<void> resetOnboarding() => _store.remove(_kOnboardingSeen);

  NoteSortOrder get noteSortOrder {
    final stored = _store.getString(_kNoteSortOrder);
    return NoteSortOrder.values.asNameMap()[stored] ?? NoteSortOrder.recent;
  }

  Future<void> saveNoteSortOrder(NoteSortOrder order) =>
      _store.setString(_kNoteSortOrder, order.name);

  /// Elimina solo las preferencias propias del usuario actual.
  /// Mantiene tema, idioma y bienvenida porque pertenecen al dispositivo.
  Future<void> clearUserData() async {
    await _store.remove(_kNoteSortOrder);
  }
}
