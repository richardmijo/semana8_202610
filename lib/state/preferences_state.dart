import 'package:material_ui/material_ui.dart';

/// Estado reactivo global del tema e idioma (heredado de Semanas 6 y 7).
///
/// Semana 8 (Tema 2, A y B.6):
/// El `ValueNotifier` sigue siendo quien redibuja `MaterialApp` cuando el usuario
/// cambia el tema o el idioma, pero vive solo en memoria RAM.
/// `AppPreferences` (`SharedPreferencesWithCache`) es su memoria persistente:
/// - Al arrancar en `main()`, leemos el valor guardado antes de `runApp(...)`
///   para evitar cualquier parpadeo visual.
/// - Cada vez que cambia, un listener lo guarda en disco automáticamente.
final ValueNotifier<ThemeMode> themePreference = ValueNotifier<ThemeMode>(
  ThemeMode.system,
);

/// `null` significa "seguir el idioma del teléfono" (accesibilidad, Tema 2 B.14).
final ValueNotifier<Locale?> localePreference = ValueNotifier<Locale?>(null);
