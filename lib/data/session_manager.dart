import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_preferences.dart';
import 'local_database.dart';

/// Contrato mínimo sobre el almacén cifrado para probar [SessionManager] sin
/// depender de los canales nativos (Keychain / Keystore) en pruebas unitarias.
abstract interface class SecureKeyValueStore {
  Future<void> write({required String key, required String? value});
  Future<String?> read({required String key});
  Future<void> delete({required String key});
}

/// Implementación real respaldada por `flutter_secure_storage`.
class _NativeSecureStore implements SecureKeyValueStore {
  const _NativeSecureStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<void> write({required String key, required String? value}) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

/// Gestión segura del token de sesión y cierre de sesión limpio.
///
/// Semana 8 (Tema 3, B.4, B.5 y B.6 - LOPDP y OWASP MASVS-STORAGE):
/// - Los secretos (como el token de sesión) van en almacenamiento cifrado
///   (Keychain en iOS/macOS, cifrado con claves protegidas en Android), NUNCA
///   en `SharedPreferences` ni en SQLite sin cifrar.
/// - La contraseña del usuario NO se guarda en ningún lugar del teléfono.
/// - Los roles y permisos los valida el servidor con el token, nunca una bandera
///   local manipulable (caso Fraunhofer SIT, Tema 2 D).
/// - Nunca imprimir el token en consola (`print` / `debugPrint`).
class SessionManager {
  SessionManager({SecureKeyValueStore? secureStore})
      : _secureStore = secureStore ?? const _NativeSecureStore();

  final SecureKeyValueStore _secureStore;

  static const String _kSessionToken = 'session_token';

  /// Guarda el token entregado por el servidor en el almacén cifrado.
  Future<void> saveToken(String token) async {
    await _secureStore.write(key: _kSessionToken, value: token);
  }

  /// Lee el token de sesión o devuelve `null` si no existe.
  Future<String?> readToken() => _secureStore.read(key: _kSessionToken);

  /// Indica si hay un token almacenado localmente.
  Future<bool> hasActiveSession() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }

  /// Cierre de sesión real (principio de supresión - LOPDP, Tema 3 B.6).
  ///
  /// Un cierre de sesión que solo navega a otra pantalla deja el token y los
  /// datos del usuario anterior en el teléfono. Aquí borramos:
  /// 1. El token del almacenamiento cifrado.
  /// 2. La base SQLite local mediante `deleteDatabase` (nunca `File.delete`).
  /// 3. Las preferencias del usuario (conservando tema e idioma del dispositivo).
  Future<void> signOut({
    required LocalDatabase database,
    required AppPreferences preferences,
  }) async {
    await _secureStore.delete(key: _kSessionToken);
    await database.deleteAll();
    await preferences.clearUserData();
  }
}
